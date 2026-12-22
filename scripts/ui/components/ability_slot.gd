class_name AbilitySlot
extends Control
## Compact chamfered square ability cooldown slot with key glyph and RDY / seconds state.
## Caches StyleBoxFlat instances to avoid per-frame allocations.

@export var icon_texture: Texture2D:
	set(v):
		if icon_texture == v:
			return
		icon_texture = v
		_refresh(true)
@export var key_glyph: String = "Q":
	set(v):
		if key_glyph == v:
			return
		key_glyph = v
		_refresh(true)
@export var ready_label: String = "RDY"
@export var cooldown_remaining: float = 0.0:
	set(v):
		var clamped := maxf(v, 0.0)
		var new_ready := clamped <= 0.01
		var new_text := ready_label if new_ready else ("%.1fs" % clamped if clamped < 2.0 else "%ds" % int(ceil(clamped)))
		cooldown_remaining = clamped
		if new_ready == _last_is_ready and new_text == _last_state_text:
			return
		_refresh(false)
@export var accent_color: Color = UITokens.ACCENT_SPIRIT_CYAN:
	set(v):
		if accent_color == v:
			return
		accent_color = v
		_rebuild_styles()
		_refresh(true)

@onready var _frame: Panel = $Frame
@onready var _icon: TextureRect = $Frame/Icon
@onready var _key_label: Label = $KeyBadge/KeyLabel
@onready var _state_label: Label = $Frame/StateLabel

var _style_ready: StyleBoxFlat = null
var _style_cooldown: StyleBoxFlat = null
var _last_is_ready: bool = false
var _last_state_text: String = ""


func _ready() -> void:
	_rebuild_styles()
	_refresh(true)


func _rebuild_styles() -> void:
	_style_ready = UITokens.make_panel_style(UITokens.SURFACE_IRON, accent_color, 2, 3, 0, 0)
	_style_cooldown = UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, UITokens.INK_OUTLINE, 2, 3, 0, 0)


func _refresh(force_style: bool = false) -> void:
	if not is_node_ready():
		return
	if _style_ready == null:
		_rebuild_styles()

	var is_ready := cooldown_remaining <= 0.01
	var state_text := ready_label if is_ready else ("%.1fs" % cooldown_remaining if cooldown_remaining < 2.0 else "%ds" % int(ceil(cooldown_remaining)))

	if force_style or is_ready != _last_is_ready:
		_frame.add_theme_stylebox_override("panel", _style_ready if is_ready else _style_cooldown)
		_icon.modulate = Color.WHITE if is_ready else Color(0.55, 0.55, 0.55, 0.55)
		_state_label.add_theme_color_override("font_color", accent_color if is_ready else UITokens.TEXT_SECONDARY)

	if force_style:
		_icon.texture = icon_texture
		_key_label.text = key_glyph

	_state_label.text = state_text
	_last_is_ready = is_ready
	_last_state_text = state_text
