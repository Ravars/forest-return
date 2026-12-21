class_name CeremonyBanner
extends PanelContainer
## Top-centered wide ceremony banner for death (REABSORBED), boss clears, and area intros.

@export var banner_title: String = "R E A B S O R B E D":
	set(v):
		banner_title = v
		_refresh()
@export var subtitle: String = "":
	set(v):
		subtitle = v
		_refresh()
@export var accent_color: Color = UITokens.ACCENT_RUST_GLOW:
	set(v):
		accent_color = v
		_refresh()

@onready var _title_label: Label = $VBox/TitleLabel
@onready var _subtitle_label: Label = $VBox/SubtitleLabel


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.08, 0.085, 0.075, 0.94), accent_color, 3, 2, 48, 18))
	_title_label.text = banner_title
	_title_label.add_theme_color_override("font_color", accent_color)
	_subtitle_label.text = subtitle
	_subtitle_label.visible = subtitle != ""
