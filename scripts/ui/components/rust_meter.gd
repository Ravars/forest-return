class_name RustMeter
extends Control
## The rust of this run under the floor's name: a bar that fills, and an icon for every Fault. Hidden while clean.

const BAR := Vector2(132.0, 14.0)
const ICON_SIZE := 30.0
const GAP := 6.0

var _shown: float = 0.0
var _flash: float = 0.0
var _revision: int = -1


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 32.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if _revision != RunPowers.revision:
		_revision = RunPowers.revision
		visible = not RunRust.is_clean()
		queue_redraw()
	if not visible:
		_shown = RunRust.level
		return
	if not is_equal_approx(_shown, RunRust.level):
		if _shown < RunRust.level:
			_flash = 1.0
		_shown = move_toward(_shown, RunRust.level, 60.0 * delta)
		queue_redraw()
	elif _flash > 0.0:
		_flash = maxf(_flash - delta * 2.0, 0.0)
		queue_redraw()


func _draw() -> void:
	var middle := size.y * 0.5
	var bar := Rect2(Vector2(size.x - BAR.x - 4.0, middle - BAR.y * 0.5), BAR)
	draw_rect(bar.grow(4.0), UITokens.INK_OUTLINE)
	draw_rect(bar, UITokens.SURFACE_ENAMEL)
	var fill := Rect2(bar.position, Vector2(BAR.x * clampf(_shown / RunRust.FULL, 0.0, 1.0), BAR.y))
	draw_rect(fill, RunRust.COLOR.lerp(Color.WHITE, _flash * 0.6))
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 4.0)), Color(1.0, 1.0, 1.0, 0.22))
	var x := bar.position.x - GAP - ICON_SIZE - 2.0
	_icon(RunRust.ICON, x, middle)
	for fault in RunRust.faults:
		x -= ICON_SIZE + GAP
		_icon(RunRust.INFO[fault]["icon"], x, middle)


func _icon(texture: Texture2D, x: float, middle: float) -> void:
	draw_texture_rect(texture, Rect2(x, middle - ICON_SIZE * 0.5, ICON_SIZE, ICON_SIZE), false)
