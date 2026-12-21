class_name PromptPill
extends PanelContainer
## Dark riveted contextual action prompt pill (e.g. "[E] FREE PLANT", "[A] CHOOSE").

@export var key_text: String = "E":
	set(v):
		key_text = v
		_refresh()
@export var action_text: String = "FREE PLANT":
	set(v):
		action_text = v
		_refresh()
@export var accent_color: Color = UITokens.ACCENT_LANTERN:
	set(v):
		accent_color = v
		_refresh()

@onready var _key_badge: Label = $HBox/KeyBadge
@onready var _action_label: Label = $HBox/ActionLabel


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, UITokens.INK_OUTLINE, 2, 4, 14, 6))
	_key_badge.text = "[%s]" % key_text
	_key_badge.add_theme_color_override("font_color", accent_color)
	_action_label.text = action_text
