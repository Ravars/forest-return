class_name KeywordTooltip
extends PanelContainer
## Floating mechanic tooltip card anchored right of boon/upgrade lists (Hades pattern).

@export var keyword_title: String = "GLASS-BREAK"
@export var keyword_body: String = "Shattering enemy fluid domes staggers and exposes weak cores."
@export var accent_color: Color = UITokens.ACCENT_ARMOR_BREAK

@onready var _title_label: Label = $VBox/TitleLabel
@onready var _body_label: Label = $VBox/BodyLabel


func _ready() -> void:
	_refresh()


func configure(p_title: String, p_body: String, p_accent: Color = UITokens.ACCENT_ARMOR_BREAK) -> void:
	keyword_title = p_title
	keyword_body = p_body
	accent_color = p_accent
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, accent_color, 2, 3, 14, 10))
	_title_label.text = keyword_title
	_title_label.add_theme_color_override("font_color", accent_color)
	_body_label.text = keyword_body
