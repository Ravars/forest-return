class_name AbilitySlot
extends Control
## Compact chamfered square ability cooldown slot with key glyph and RDY / seconds state.

@export var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		_refresh()
@export var key_glyph: String = "Q":
	set(v):
		key_glyph = v
		_refresh()
@export var ready_label: String = "RDY"
@export var cooldown_remaining: float = 0.0:
	set(v):
		cooldown_remaining = maxf(v, 0.0)
		_refresh()
@export var accent_color: Color = UITokens.ACCENT_SPIRIT_CYAN

@onready var _frame: Panel = $Frame
@onready var _icon: TextureRect = $Frame/Icon
@onready var _key_label: Label = $KeyBadge/KeyLabel
@onready var _state_label: Label = $Frame/StateLabel


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return

	var is_ready := cooldown_remaining <= 0.01
	var border := accent_color if is_ready else UITokens.INK_OUTLINE
	_frame.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_IRON if is_ready else UITokens.SURFACE_OBSIDIAN, border, 2, 3, 0, 0))
	_icon.texture = icon_texture
	_icon.modulate = Color.WHITE if is_ready else Color(0.55, 0.55, 0.55, 0.55)
	_key_label.text = key_glyph

	if is_ready:
		_state_label.text = ready_label
		_state_label.add_theme_color_override("font_color", accent_color)
	else:
		_state_label.text = "%.1fs" % cooldown_remaining if cooldown_remaining < 2.0 else "%ds" % int(ceil(cooldown_remaining))
		_state_label.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
