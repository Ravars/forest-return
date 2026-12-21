class_name MobileVirtualJoystick
extends Control
## Multi-touch virtual analog joystick for mobile gameplay.
## Emits normalized 2D movement input matching Input.get_vector() axes:
##   x in [-1, 1] (left -> right), y in [-1, 1] (up -> down).

signal direction_changed(direction: Vector2)

@export var pad_texture: Texture2D
@export var pad_highlight_texture: Texture2D
@export var nub_texture: Texture2D
@export var nub_highlight_texture: Texture2D
@export var deadzone: float = 0.14
@export var max_radius: float = 92.0
@export var nub_size_ratio: float = 0.46
@export var idle_modulate: Color = Color(1.0, 1.0, 1.0, 0.78)
@export var active_modulate: Color = Color(1.0, 1.0, 1.0, 0.96)
@export var highlight_tint: Color = Color(0.95, 0.74, 0.28, 0.88)
@export var allow_mouse_for_testing: bool = true

var output_vector: Vector2 = Vector2.ZERO
var is_active: bool = false

var _active_finger_id: int = -1
var _mouse_dragging: bool = false
var _pad_rect: TextureRect
var _pad_highlight_rect: TextureRect
var _nub_container: Control
var _nub_rect: TextureRect
var _nub_highlight_rect: TextureRect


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
			reset_stick()


func _build_visuals() -> void:
	_pad_rect = _create_texture_rect(&"Pad", pad_texture, true)
	_pad_highlight_rect = _create_texture_rect(&"PadHighlight", pad_highlight_texture, true)
	_pad_highlight_rect.modulate = highlight_tint
	_pad_highlight_rect.visible = false

	_nub_container = Control.new()
	_nub_container.name = "NubPivot"
	_nub_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nub_container)

	_nub_rect = _create_texture_rect(&"Nub", nub_texture, false)
	_nub_container.add_child(_nub_rect)
	_nub_highlight_rect = _create_texture_rect(&"NubHighlight", nub_highlight_texture, false)
	_nub_highlight_rect.modulate = highlight_tint
	_nub_highlight_rect.visible = false
	_nub_container.add_child(_nub_highlight_rect)


func _create_texture_rect(node_name: StringName, tex: Texture2D, add_as_child: bool) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if add_as_child:
		add_child(rect)
	return rect


func _refresh_layout() -> void:
	if _pad_rect == null:
		return
	var full_size := size
	if full_size.x <= 1.0 or full_size.y <= 1.0:
		full_size = custom_minimum_size

	_pad_rect.position = Vector2.ZERO
	_pad_rect.size = full_size
	_pad_highlight_rect.position = Vector2.ZERO
	_pad_highlight_rect.size = full_size

	var nub_side := minf(full_size.x, full_size.y) * clampf(nub_size_ratio, 0.25, 0.7)
	var nub_size := Vector2(nub_side, nub_side)
	_nub_container.size = nub_size
	_nub_rect.position = Vector2.ZERO
	_nub_rect.size = nub_size
	_nub_highlight_rect.position = Vector2.ZERO
	_nub_highlight_rect.size = nub_size

	_position_nub(output_vector * _effective_radius())


func _effective_radius() -> float:
	var half_min := minf(size.x, size.y) * 0.5
	if half_min > 1.0:
		return minf(max_radius, half_min * 0.72)
	return max_radius


func _get_center() -> Vector2:
	var full_size := size if (size.x > 1.0 and size.y > 1.0) else custom_minimum_size
	return full_size * 0.5


func _is_point_inside_pad(local_pos: Vector2) -> bool:
	var center := _get_center()
	var hit_radius := minf(center.x, center.y) * 1.15
	return local_pos.distance_to(center) <= maxf(hit_radius, max_radius)


func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _active_finger_id == -1 and _is_point_inside_pad(touch.position):
				_active_finger_id = touch.index
				is_active = true
				_update_from_local_pos(touch.position)
				accept_event()
		elif touch.index == _active_finger_id:
			reset_stick()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _active_finger_id:
			_update_from_local_pos(drag.position)
			accept_event()
	elif allow_mouse_for_testing and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _is_point_inside_pad(mb.position):
				_mouse_dragging = true
				is_active = true
				_update_from_local_pos(mb.position)
				accept_event()
			elif not mb.pressed and _mouse_dragging:
				reset_stick()
				accept_event()
	elif allow_mouse_for_testing and event is InputEventMouseMotion:
		if _mouse_dragging:
			var mm := event as InputEventMouseMotion
			_update_from_local_pos(mm.position)
			accept_event()


func _update_from_local_pos(local_pos: Vector2) -> void:
	var center := _get_center()
	var radius := maxf(_effective_radius(), 1.0)
	var offset := local_pos - center
	var dist := offset.length()
	var clamped_offset := offset.normalized() * minf(dist, radius) if dist > 0.001 else Vector2.ZERO
	_position_nub(clamped_offset)

	var norm_len := clamped_offset.length() / radius
	var new_vec := Vector2.ZERO
	if norm_len > deadzone:
		var rescaled := clampf((norm_len - deadzone) / maxf(1.0 - deadzone, 0.001), 0.0, 1.0)
		new_vec = clamped_offset.normalized() * rescaled

	_set_output_vector(new_vec)
	_update_visual_state()


func _position_nub(offset_from_center: Vector2) -> void:
	if _nub_container == null:
		return
	var center := _get_center()
	_nub_container.position = center - (_nub_container.size * 0.5) + offset_from_center


func _set_output_vector(new_vec: Vector2) -> void:
	if output_vector.is_equal_approx(new_vec):
		return
	output_vector = new_vec
	direction_changed.emit(output_vector)


func _update_visual_state() -> void:
	modulate = active_modulate if is_active else idle_modulate
	if _pad_highlight_rect != null:
		_pad_highlight_rect.visible = is_active
	if _nub_highlight_rect != null:
		_nub_highlight_rect.visible = is_active


## Programmatic helper for automated tests.
func set_virtual_drag(normalized_dir: Vector2) -> void:
	var clamped := normalized_dir.limit_length(1.0)
	is_active = clamped.length() > 0.001
	_position_nub(clamped * _effective_radius())
	if clamped.length() <= deadzone:
		_set_output_vector(Vector2.ZERO)
	else:
		_set_output_vector(clamped)
	_update_visual_state()


func reset_stick() -> void:
	_active_finger_id = -1
	_mouse_dragging = false
	is_active = false
	_position_nub(Vector2.ZERO)
	_set_output_vector(Vector2.ZERO)
	_update_visual_state()
