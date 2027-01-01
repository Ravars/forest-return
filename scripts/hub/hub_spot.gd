class_name HubSpot
extends Area3D
## A ring on the floor that takes scrap or seeds: stand in it until it closes. Works the same on keyboard, gamepad and
## touch because it needs no button. The price is only shown here; whoever listens to `paid` takes it.

signal paid

enum Money { SCRAP, SEEDS }

const RING_SHADER := preload("res://assets/vfx/tank/shaders/fx_charge_ring.gdshader")
const ICONS := {Money.SCRAP: preload("res://assets/ui/icon_scrap.svg"), Money.SEEDS: preload("res://assets/ui/icon_seed.svg")}
const COLORS := {Money.SCRAP: Color("#FFB347"), Money.SEEDS: Color("#4DFFBE")}
const COLOR_SHORT := Color("#A9B3AE")
const NEAR := 4.0
const FAR := 7.0

@export var money: Money = Money.SCRAP
@export var price: int = 10
@export var title: String = ""
@export_range(0.2, 3.0, 0.1) var hold_time: float = 1.2
@export var radius: float = 1.0

var open: bool = true:
	set(value):
		open = value
		visible = value
		_progress = 0.0

var _visitors: Array[Node3D] = []
var _progress: float = 0.0
var _ring: ShaderMaterial = null
var _sign: Node3D = null
var _title: Label3D = null
var _price: Label3D = null
var _icon: Sprite3D = null
var _shown_short: int = -1


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius * 0.85
	cylinder.height = 2.0
	shape.shape = cylinder
	shape.position.y = 1.0
	add_child(shape)
	_ring = SharedFx.ground_quad(self, global_position + Vector3.UP * 0.05, radius * 1.25, RING_SHADER).material_override as ShaderMaterial
	_sign = Node3D.new()
	add_child(_sign)
	_title = WorldSign3D.make_label(title, Color.WHITE)
	_title.position.y = 2.6
	_sign.add_child(_title)
	_icon = WorldSign3D.make_icon(ICONS[money], 0.42)
	_icon.position = Vector3(-0.34, 1.9, 0.0)
	_sign.add_child(_icon)
	_price = WorldSign3D.make_label(str(price), COLORS[money])
	_price.position = Vector3(0.24, 1.9, 0.0)
	_sign.add_child(_price)
	body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerBase:
			_visitors.append(body))
	body_exited.connect(func(body: Node3D) -> void: _visitors.erase(body))
	_show_price()


func missing() -> int:
	return maxi(price - (HubGarden.scrap if money == Money.SCRAP else HubGarden.seeds), 0)


func _physics_process(delta: float) -> void:
	if not open:
		return
	_visitors = _visitors.filter(func(body: Variant) -> bool: return is_instance_valid(body) and (body as Node3D).is_inside_tree())
	var filling := not _visitors.is_empty() and missing() == 0
	_progress = clampf(_progress + (delta if filling else -delta * 2.0) / hold_time, 0.0, 1.0)
	_ring.set_shader_parameter(&"fill", _progress)
	_show_price()
	if _progress >= 1.0:
		open = false
		paid.emit()


func _process(_delta: float) -> void:
	if not open:
		return
	# Signs only speak up close by, or a finished hall would be full of them.
	var nearest := FAR
	for player in CoopPlayerSpawner.get_all_players(self):
		nearest = minf(nearest, player.global_position.distance_to(global_position))
	var shown := 1.0 - smoothstep(NEAR, FAR, nearest)
	_sign.visible = shown > 0.02
	for part: Node in [_title, _price, _icon]:
		(part as Node3D).set(&"modulate", Color(part.get(&"modulate"), shown))
	_title.outline_modulate.a = shown
	_price.outline_modulate.a = shown


func _show_price() -> void:
	var short := missing()
	if short == _shown_short:
		return
	_shown_short = short
	var color: Color = COLORS[money] if short == 0 else COLOR_SHORT
	_ring.set_shader_parameter(&"color", color)
	_ring.set_shader_parameter(&"sap", color.lightened(0.4))
	_price.modulate = Color(color, _price.modulate.a)
	_icon.visible = price > 0
	if price == 0:
		_price.text = "PLANT"
		_price.position.x = 0.0
		return
	_price.text = str(price) if short == 0 else "%d / %d" % [price - short, price]
	# Icon and number together stay centred over the ring.
	var half := _price.text.length() * 0.085
	_icon.position.x = -half - 0.08
	_price.position.x = 0.26
