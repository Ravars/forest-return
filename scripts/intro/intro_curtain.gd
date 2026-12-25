class_name IntroCurtain
extends CanvasLayer
## Black fades, film bars and the skip button of the intro. Under the story screen's text it stays out of the way.

signal skip_pressed

@onready var _black: ColorRect = $Root/Black
@onready var _top: ColorRect = $Root/Top
@onready var _bottom: ColorRect = $Root/Bottom
@onready var _skip: Button = $Root/Skip

const BAR := 0.09 # Share of the screen height, each.

var _fade: Tween = null
var _bars: float = 0.0


func _ready() -> void:
	_skip.visible = false
	_skip.pressed.connect(func() -> void:
		_skip.visible = false
		skip_pressed.emit())
	_show_bars(0.0)


func is_black() -> bool:
	return _black.color.a > 0.99


func set_black(alpha: float) -> void:
	if _fade != null:
		_fade.kill()
	_black.color.a = alpha


func fade(to_alpha: float, duration: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_black, ^"color:a", to_alpha, duration)
	await _fade.finished


## Bars and the skip button: on while the player only watches.
func set_film(on: bool, can_skip: bool = true) -> void:
	create_tween().tween_method(_show_bars, _bars, 1.0 if on else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_skip.visible = on and can_skip
	if _skip.visible:
		_skip.grab_focus()


func _show_bars(amount: float) -> void:
	_bars = amount
	_top.anchor_bottom = BAR * amount
	_bottom.anchor_top = 1.0 - BAR * amount
	_top.offset_bottom = 0.0
	_bottom.offset_top = 0.0
