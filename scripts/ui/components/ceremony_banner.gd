class_name CeremonyBanner
extends Control
## Big words over a dark brush stroke: a floor's name, a cleared room, a fallen boss.

@export var banner_title: String = "Reabsorbed":
	set(v):
		banner_title = v
		_refresh()
@export var subtitle: String = "":
	set(v):
		subtitle = v
		_refresh()
@export var accent_color: Color = UITokens.TEXT_PRIMARY:
	set(v):
		accent_color = v
		_refresh()

@onready var _title: Label = $Column/Title
@onready var _subtitle: Label = $Column/Subtitle
@onready var _column: Control = $Column
@onready var _stroke: Control = $Stroke

var _tween: Tween = null


func _ready() -> void:
	_refresh()


## Sweeps in, stays for `hold` seconds and leaves.
func announce(title: String, line: String, color: Color, hold: float = 1.8) -> void:
	banner_title = title
	subtitle = line
	accent_color = color
	appear()
	_tween.tween_interval(hold)
	_tween.tween_property(self, ^"modulate:a", 0.0, 0.5)
	_tween.tween_callback(hide)


func appear() -> void:
	if _tween != null:
		_tween.kill()
	show()
	modulate.a = 0.0
	_stroke.pivot_offset = _stroke.size * 0.5
	_stroke.scale = Vector2(0.3, 1.0)
	_column.pivot_offset = _column.size * 0.5
	_column.scale = Vector2.ONE * 1.12
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, 0.22)
	_tween.parallel().tween_property(_stroke, ^"scale:x", 1.0, 0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_column, ^"scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func dismiss() -> void:
	if _tween != null:
		_tween.kill()
	hide()


func _refresh() -> void:
	if not is_node_ready():
		return
	_title.text = banner_title
	_title.add_theme_color_override(&"font_color", accent_color)
	_subtitle.text = subtitle
	_subtitle.visible = subtitle != ""
