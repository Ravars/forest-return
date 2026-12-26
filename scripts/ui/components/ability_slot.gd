class_name AbilitySlot
extends Control
## One of the player's moves: icon, key, a shade that wipes away as it recharges, and buds for its charges.

@export var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		_refresh()
@export var key_glyph: String = "Q":
	set(v):
		key_glyph = v
		_refresh()
@export var accent_color: Color = UITokens.ACCENT_SPIRIT_CYAN:
	set(v):
		accent_color = v
		_refresh()
## What a full recharge takes. Learned from the highest value seen when left at 0.
@export var cooldown_total: float = 0.0
@export var cooldown_remaining: float = 0.0:
	set(v):
		var next := maxf(v, 0.0)
		if is_equal_approx(next, cooldown_remaining):
			return
		var was_ready := is_ready_now()
		cooldown_remaining = next
		cooldown_total = maxf(cooldown_total, cooldown_remaining)
		if is_ready_now() != was_ready:
			_refresh()
			if is_ready_now():
				_celebrate()
		if is_node_ready():
			var next_text := "" if is_ready_now() else ("%.1f" % cooldown_remaining if cooldown_remaining < 1.0 else str(ceili(cooldown_remaining)))
			if _timer.text != next_text:
				_timer.text = next_text
			_shade.queue_redraw()
@export var charges: int = 0:
	set(v):
		if v > charges and is_node_ready():
			_celebrate()
		charges = v
		_refresh()
@export var max_charges: int = 0:
	set(v):
		max_charges = v
		_refresh()

@onready var _leaf: Panel = $Leaf
@onready var _icon: TextureRect = $Leaf/Icon
@onready var _shade: Control = $Leaf/Shade
@onready var _timer: Label = $Leaf/Timer
@onready var _key: Label = $Key/Label
@onready var _buds: Control = $Buds

var _plate: InkPlate = null


func _ready() -> void:
	_plate = UITokens.make_panel_style(Color("#2C2D23F0"), accent_color, 3, 8, 0, 0)
	_leaf.add_theme_stylebox_override(&"panel", _plate)
	_shade.draw.connect(_draw_shade)
	_buds.draw.connect(_draw_buds)
	_refresh()


func is_ready_now() -> bool:
	return cooldown_remaining <= 0.01 and (max_charges == 0 or charges > 0)


func show_key(on: bool) -> void:
	($Key as Control).visible = on


func _refresh() -> void:
	if not is_node_ready():
		return
	_icon.texture = icon_texture
	_key.text = key_glyph
	var ready_now := is_ready_now()
	_icon.modulate = Color.WHITE if ready_now else Color(0.6, 0.6, 0.6, 0.75)
	_plate.rim = accent_color if ready_now else Color("#55543C")
	_plate.glow = 0.25 if ready_now else 0.0
	_buds.queue_redraw()


func _celebrate() -> void:
	if not is_inside_tree():
		return
	_leaf.pivot_offset = _leaf.size * 0.5
	_leaf.scale = Vector2.ONE * 1.16
	_leaf.modulate = Color(1.7, 1.7, 1.5)
	var tween := create_tween().set_parallel()
	tween.tween_property(_leaf, ^"scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_leaf, ^"modulate", Color.WHITE, 0.3)


## A dark wedge that shrinks clockwise.
func _draw_shade() -> void:
	if cooldown_remaining <= 0.01 or cooldown_total <= 0.0:
		return
	var part := clampf(cooldown_remaining / cooldown_total, 0.0, 1.0)
	var center := _shade.size * 0.5
	var points := PackedVector2Array([center])
	for i in 33:
		points.append(center + Vector2.UP.rotated(-TAU * minf(part, 0.999) * (1.0 - i / 32.0)) * center.x * 1.5)
	if part > 0.004:
		_shade.draw_colored_polygon(points, Color(0.02, 0.025, 0.015, 0.62))


func _draw_buds() -> void:
	var from := _buds.size.x * 0.5 - 8.0 * (max_charges - 1)
	for i in max_charges:
		var at := Vector2(from + 16.0 * i, _buds.size.y * 0.5)
		for ring in [[8.0, UITokens.INK_OUTLINE], [5.0, accent_color if i < charges else Color("#45463A")]]:
			var r: float = ring[0]
			_buds.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), ring[1])
