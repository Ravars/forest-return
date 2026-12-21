class_name BoonSocket
extends Control
## 45° rotated chamfered diamond socket for active Plant/Mask boons (Hades-inspired).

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
@export var socket_label: String = "":
	set(v):
		socket_label = v
		_refresh()

@onready var _diamond_bg: Panel = $DiamondBG
@onready var _icon: TextureRect = $Icon
@onready var _level_badge: Label = $LevelBadge


func _ready() -> void:
	_refresh()


func configure(p_icon: Texture2D, p_rarity: int, p_level: int = 1, p_filled: bool = true) -> void:
	icon_texture = p_icon
	rarity = p_rarity
	level = p_level
	filled = p_filled


func _refresh() -> void:
	if not is_node_ready():
		return

	var bg := UITokens.SURFACE_IRON if filled else Color(0.10, 0.11, 0.095, 0.65)
	var border := UITokens.get_rarity_color(rarity) if filled else UITokens.INK_OUTLINE
	_diamond_bg.add_theme_stylebox_override("panel", UITokens.make_panel_style(bg, border, 3 if filled else 2, 2, 0, 0))

	_icon.texture = icon_texture
	_icon.visible = filled and icon_texture != null

	if filled and level > 0:
		_level_badge.text = "Lv.%d" % level
		_level_badge.visible = true
	elif socket_label != "":
		_level_badge.text = socket_label
		_level_badge.visible = true
	else:
		_level_badge.visible = false
