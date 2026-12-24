class_name TouchActionButton
extends Control
## Multi-touch combat/utility action button supporting tap and hold-and-release.
## `waiting` darkens it from the top while the move recharges.

signal action_pressed(action_name: StringName)
signal action_released(action_name: StringName)

@export var action_name: StringName = &""
@export var base_texture: Texture2D
@export var highlight_texture: Texture2D
@export var icon_texture: Texture2D
@export var caption_text: String = ""
@export var icon_scale_ratio: float = 0.52
@export var is_circular_hitbox: bool = true
@export var idle_modulate: Color = Color(1.0, 1.0, 1.0, 0.82)
@export var pressed_modulate: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var icon_tint: Color = Color(0.95, 0.94, 0.88, 0.96)
@export var highlight_tint: Color = Color(0.95, 0.74, 0.28, 0.92)
@export var pressed_scale: float = 0.93
@export var allow_mouse_for_testing: bool = true

var is_pressed: bool = false
## 1 right after use, 0 when ready.
var waiting: float = 0.0:
	set(v):
		if is_equal_approx(waiting, v):
			return
		waiting = v
		if _shade != null:
			_shade.queue_redraw()
			_icon_rect.modulate = icon_tint * (Color(0.55, 0.55, 0.55) if v > 0.0 else Color.WHITE)

var _active_finger_id: int = -1
var _mouse_pressed: bool = false
var _base_rect: TextureRect
var _highlight_rect: TextureRect
var _icon_rect: TextureRect
var _caption_label: Label
var _shade: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_visuals()
	_refresh_layout()
	_update_visual_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_refresh_layout()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			force_release()


func _build_visuals() -> void:
	_base_rect = _make_tex(&"Base", base_texture)
	_highlight_rect = _make_tex(&"Highlight", highlight_texture)
	_highlight_rect.modulate = highlight_tint
	_highlight_rect.visible = false

	_icon_rect = _make_tex(&"Icon", icon_texture)
	_icon_rect.modulate = icon_tint

	_shade = Control.new()
	_shade.name = "Shade"
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)

	_caption_label = Label.new()
	_caption_label.name = "Caption"
	_caption_label.text = caption_text
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_label.add_theme_font_size_override("font_size", 17)
	_caption_label.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90, 0.92))
	_caption_label.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.07, 0.9))
	_caption_label.add_theme_constant_override("outline_size", 6)
	_caption_label.visible = not caption_text.is_empty()
	add_child(_caption_label)


func _make_tex(node_name: StringName, tex: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _refresh_layout() -> void:
	if _base_rect == null:
		return
	var full_size := size if (size.x > 1.0 and size.y > 1.0) else custom_minimum_size
	pivot_offset = full_size * 0.5

	_base_rect.position = Vector2.ZERO
	_base_rect.size = full_size
	_highlight_rect.position = Vector2.ZERO
	_highlight_rect.size = full_size
	_shade.size = full_size

	var icon_side := minf(full_size.x, full_size.y) * clampf(icon_scale_ratio, 0.25, 0.8)
	var icon_offset_y := -full_size.y * 0.06 if not caption_text.is_empty() else 0.0
	_icon_rect.size = Vector2(icon_side, icon_side)
	_icon_rect.position = (full_size - _icon_rect.size) * 0.5 + Vector2(0.0, icon_offset_y)

	_caption_label.position = Vector2(0.0, full_size.y * 0.68)
	_caption_label.size = Vector2(full_size.x, full_size.y * 0.26)
	_caption_label.text = caption_text
	_caption_label.visible = not caption_text.is_empty()


func set_icon(texture: Texture2D) -> void:
	icon_texture = texture
	_icon_rect.texture = texture


## The part of a circle that is still to recharge.
func _draw_shade() -> void:
	if waiting <= 0.0:
		return
	var center := _shade.size * 0.5
	var points := PackedVector2Array([center])
	for i in 33:
		points.append(center + Vector2.UP.rotated(-TAU * minf(waiting, 0.999) * (1.0 - i / 32.0)) * center.x * 0.86)
	_shade.draw_colored_polygon(points, Color(0.02, 0.025, 0.015, 0.6))


func set_caption(text: String) -> void:
	if caption_text == text:
		return
	caption_text = text
	_refresh_layout()


func _is_point_inside(local_pos: Vector2) -> bool:
	var full_size := size if (size.x > 1.0 and size.y > 1.0) else custom_minimum_size
	if not is_circular_hitbox:
		return Rect2(Vector2.ZERO, full_size).has_point(local_pos)
	var center := full_size * 0.5
	var radius := minf(center.x, center.y) * 1.08
	return local_pos.distance_to(center) <= radius


func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _active_finger_id == -1 and _is_point_inside(touch.position):
				_active_finger_id = touch.index
				_set_pressed(true)
				accept_event()
		elif touch.index == _active_finger_id:
			_active_finger_id = -1
			_set_pressed(false)
			accept_event()
	elif allow_mouse_for_testing and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _is_point_inside(mb.position):
				_mouse_pressed = true
				_set_pressed(true)
				accept_event()
			elif not mb.pressed and _mouse_pressed:
				_mouse_pressed = false
				_set_pressed(false)
				accept_event()


func _set_pressed(pressed: bool) -> void:
	if is_pressed == pressed:
		return
	is_pressed = pressed
	_update_visual_state()
	if is_pressed:
		action_pressed.emit(action_name)
	else:
		action_released.emit(action_name)


func _update_visual_state() -> void:
	modulate = pressed_modulate if is_pressed else idle_modulate
	scale = Vector2.ONE * (pressed_scale if is_pressed else 1.0)
	if _highlight_rect != null:
		_highlight_rect.visible = is_pressed


## Programmatic helpers for automated tests.
func simulate_press() -> void:
	_set_pressed(true)


func simulate_release() -> void:
	_set_pressed(false)


func force_release() -> void:
	_active_finger_id = -1
	_mouse_pressed = false
	_set_pressed(false)
