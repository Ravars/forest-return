class_name BoonSocket
extends Control
## One power as a leaf: its icon, a rim in the colour of its strength, and a bud for every level.

@export var filled: bool = false:
	set(v):
		filled = v
		_refresh()
@export var rarity: int = UITokens.Rarity.SPROUT:
	set(v):
		rarity = v
		_refresh()
@export var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		_refresh()
@export var level: int = 1:
	set(v):
		level = v
		_refresh()

@onready var _leaf: Panel = $Leaf
@onready var _icon: TextureRect = $Leaf/Icon
@onready var _buds: Control = $Buds


func _ready() -> void:
	_buds.draw.connect(_draw_buds)
	_refresh()


func configure(p_icon: Texture2D, p_rarity: int, p_level: int = 1, p_filled: bool = true) -> void:
	var is_new := p_filled and (not filled or p_icon != icon_texture or p_level > level)
	icon_texture = p_icon
	rarity = p_rarity
	level = p_level
	filled = p_filled
	if is_new and is_inside_tree():
		pop()


## A short swell, for what just changed.
func pop() -> void:
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 1.35
	create_tween().tween_property(self, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	if not is_node_ready():
		return
	var color := UITokens.get_rarity_color(rarity)
	var plate := UITokens.make_panel_style(Color("#2C2D23F0") if filled else Color(0.08, 0.085, 0.06, 0.4), color if filled else Color(1, 1, 1, 0.08), 3, 6, 0, 0)
	plate.nick = 4.0
	plate.shadow = 0.35 if filled else 0.0
	_leaf.add_theme_stylebox_override(&"panel", plate)
	_icon.texture = icon_texture
	_icon.visible = filled
	_buds.queue_redraw()


func _draw_buds() -> void:
	if not filled or level <= 0:
		return
	var step := 13.0
	var from := _buds.size.x * 0.5 - step * (level - 1) * 0.5
	for i in level:
		var at := Vector2(from + step * i, _buds.size.y * 0.5)
		for ring in [[6.5, UITokens.INK_OUTLINE], [4.0, UITokens.get_rarity_color(rarity)]]:
			var r: float = ring[0]
			_buds.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), ring[1])
