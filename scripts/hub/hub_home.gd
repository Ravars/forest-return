class_name HubHome
extends Node3D
## The home of one rat. Dark until that rat is home; then its windows light up. Stands around its model (`Model`, whose
## `Glow` is everything that shines). While it is empty, whoever comes near reads where its rat may be found.

const SIGN_NEAR := 3.0
const SIGN_FAR := 5.0

## The node name of the rat who lives here.
@export var rat_name: StringName = &""
@export var light_color: Color = Color(1.0, 0.72, 0.38)
@export var light_at: Vector3 = Vector3(0.0, 1.9, 2.0)
@export var light_energy: float = 3.0

var is_lit: bool = false

var _light: OmniLight3D = null
var _sign: Label3D = null


func _ready() -> void:
	add_to_group(&"hub_homes")
	_light = OmniLight3D.new()
	_light.light_color = light_color
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.2
	_light.position = light_at
	add_child(_light)
	for entry: Dictionary in RatDoorSpot.LANTERNS:
		if entry["name"] == String(rat_name):
			_sign = WorldSign3D.make_label("%s\n%s" % [String(rat_name).to_upper(), entry["hint"]], UITokens.TEXT_SECONDARY)
			_sign.font_size = 34
			_sign.position = Vector3(0.0, 1.5, 2.2)
			add_child(_sign)
	_show(false)


## HubLife says whether the rat is home.
func refresh(at_home: bool) -> void:
	if at_home != is_lit:
		_show(at_home)


func _show(lit: bool) -> void:
	is_lit = lit
	for part: Node3D in get_node(^"Model").find_children("Glow*", "MeshInstance3D", true, false):
		part.visible = lit
	_light.visible = lit
	_light.light_energy = light_energy
	if _sign != null:
		_sign.visible = false


func _process(_delta: float) -> void:
	if _sign == null or is_lit or not is_visible_in_tree():
		return
	var nearest := SIGN_FAR
	for player in CoopPlayerSpawner.get_all_players(self):
		nearest = minf(nearest, player.global_position.distance_to(_sign.global_position))
	var shown := 1.0 - smoothstep(SIGN_NEAR, SIGN_FAR, nearest)
	_sign.visible = shown > 0.02
	_sign.modulate.a = shown
	_sign.outline_modulate.a = shown
