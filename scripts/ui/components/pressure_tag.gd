class_name PressureTag
extends Label
## The pressure of this run under the floor's name, with the time left on the Shift Clock. Hidden without pressure.

func _init() -> void:
	theme_type_variation = &"MicroLabel"
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_constant_override(&"outline_size", 8)
	add_theme_color_override(&"font_outline_color", UITokens.INK_OUTLINE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var pressure := RunPressure.total()
	visible = pressure > 0
	if not visible:
		return
	var late := false
	var words := "PRESSURE %d" % pressure
	if RunPressure.level(RunPressure.SHIFT) > 0:
		var left := ceili(RunPressure.shift_left())
		late = left <= 0
		words += "  ·  SHIFT OVER" if late else "  ·  %d:%02d" % [left / 60, left % 60]
	if words != text:
		text = words
		add_theme_color_override(&"font_color", UITokens.ACCENT_DANGER_GLOW if late else RunPressure.COLOR)
