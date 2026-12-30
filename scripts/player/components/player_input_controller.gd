class_name PlayerInputController
extends Node
## Dedicated player input & action buffer controller.
## Projects WASD movement into the active isometric camera's horizontal plane
## and supports programmatic input injection for automated testing.

## Light attack or Special was pressed while `interact_ready` was on.
signal interact_pressed

@export var buffer_duration: float = 0.22

var body: Node3D
var player_index: int = 0
var use_simulated_input: bool = false
var touch_controls_active: bool = false
## On while the player stands at somebody to talk to: Light attack and Special then talk instead.
var interact_ready: bool = false

var _deaf_frames: int = 0
## The light attack button has been down since a press that counted as an attack.
var _repeat_armed: bool = false
var _last_attack_was_mouse: bool = false
var _mouse_moved: bool = false
var _interact_sources: Dictionary = {}
var _simulated_move: Vector3 = Vector3.ZERO
var _simulated_held: Dictionary = {}
var _virtual_move: Vector2 = Vector2.ZERO
var _virtual_held: Dictionary = {}
var _buffers: Dictionary = {
	&"attack_light": 0.0,
	&"attack_heavy": 0.0,
	&"dash": 0.0,
	&"special": 0.0,
}


## The press that closed a menu must not also swing or dash.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_deaf_frames = 3


func _input(event: InputEvent) -> void:
	if use_simulated_input or touch_controls_active:
		return
	if event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length_squared() > 1.0:
			_mouse_moved = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_mouse_moved = true
		_last_attack_was_mouse = true
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc in [KEY_J, KEY_K, KEY_Q, KEY_E]:
			_last_attack_was_mouse = false
		if interact_ready and kc == KEY_F and _deaf_frames <= 0:
			interact_pressed.emit()
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35):
		_last_attack_was_mouse = false


func set_interact_source(source_id: StringName, active: bool) -> void:
	if active:
		_interact_sources[source_id] = true
	else:
		_interact_sources.erase(source_id)
	interact_ready = not _interact_sources.is_empty()


func setup(p_body: Node3D, p_buffer_duration: float) -> void:
	body = p_body
	buffer_duration = maxf(p_buffer_duration, 0.05)


func update_inputs(delta: float) -> void:
	for action in _buffers.keys():
		if _buffers[action] > 0.0:
			_buffers[action] = maxf(_buffers[action] - delta, 0.0)

	if use_simulated_input or touch_controls_active:
		return

	if _deaf_frames > 0:
		_deaf_frames -= 1
		return

	for action in _buffers.keys():
		if Input.is_action_just_pressed(_resolve_action(action)):
			_press(action)


func _press(action: StringName) -> void:
	if interact_ready and (action == &"attack_light" or action == &"special"):
		interact_pressed.emit()
		return
	_buffers[action] = buffer_duration
	if action == &"attack_light":
		_repeat_armed = true


func get_move_direction() -> Vector3:
	if use_simulated_input:
		return _simulated_move.normalized() if _simulated_move.length_squared() > 0.0001 else Vector3.ZERO

	var raw := _virtual_move if _virtual_move.length_squared() > 0.0001 else Input.get_vector(
		_resolve_action(&"move_left"),
		_resolve_action(&"move_right"),
		_resolve_action(&"move_up"),
		_resolve_action(&"move_down")
	)
	if raw.length_squared() < 0.0001:
		return Vector3.ZERO

	return _project_to_camera_plane(raw)


## Returns the horizontal direction from the player toward the mouse cursor when mouse aiming is active.
## Returns Vector3.ZERO when using a controller, touch controls, or simulated test input.
func get_pointer_direction() -> Vector3:
	if not _uses_mouse_aim() or body == null or get_viewport() == null:
		return Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_origin := cam.project_ray_origin(mouse_pos)
	var ray_dir := cam.project_ray_normal(mouse_pos)
	var plane := Plane(Vector3.UP, body.global_position.y)
	var hit_pos: Variant = plane.intersects_ray(ray_origin, ray_dir)
	if hit_pos is Vector3:
		var delta_pos: Vector3 = (hit_pos as Vector3) - body.global_position
		delta_pos.y = 0.0
		if delta_pos.length_squared() > 0.01:
			return delta_pos.normalized()
	return Vector3.ZERO


## Whether the player should passively rotate toward the mouse cursor while idle.
func should_face_pointer() -> bool:
	return _uses_mouse_aim() and _mouse_moved


## `prefer_pointer` keeps mouse aim while walking (charging with the right button held).
func get_aim_direction(fallback_forward: Vector3, prefer_pointer: bool = false) -> Vector3:
	# If this player uses a joypad and tilts the right stick, prioritize twin-stick aim.
	var joy_id := _get_active_joypad_id()
	if not use_simulated_input and not touch_controls_active and joy_id >= 0:
		var rx := Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_Y)
		var rvec := Vector2(rx, ry)
		if rvec.length() > 0.25:
			var projected := _project_to_camera_plane(rvec)
			if projected.length_squared() > 0.0001:
				return projected

	var move_dir := get_move_direction()
	var mouse_active := _uses_mouse_aim()
	var mouse_btn_held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var pointer_first := mouse_active and (
		_last_attack_was_mouse
		or mouse_btn_held
		or (prefer_pointer and _mouse_moved)
	)
	if pointer_first:
		var ptr_dir := get_pointer_direction()
		if ptr_dir.length_squared() > 0.0001:
			return ptr_dir

	if move_dir.length_squared() > 0.0001:
		return move_dir

	if mouse_active and _mouse_moved:
		var ptr_dir := get_pointer_direction()
		if ptr_dir.length_squared() > 0.0001:
			return ptr_dir

	return fallback_forward


func _project_to_camera_plane(raw: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null:
		var cam_forward := -cam.global_transform.basis.z
		cam_forward.y = 0.0
		cam_forward = cam_forward.normalized() if cam_forward.length_squared() > 0.0001 else Vector3.FORWARD
		var cam_right := cam.global_transform.basis.x
		cam_right.y = 0.0
		cam_right = cam_right.normalized() if cam_right.length_squared() > 0.0001 else Vector3.RIGHT
		var world_dir := cam_right * raw.x - cam_forward * raw.y
		return world_dir.normalized() if world_dir.length_squared() > 0.0001 else Vector3.ZERO
	return Vector3(raw.x, 0.0, raw.y).normalized()


func _resolve_action(base_action: StringName) -> StringName:
	var csm := _get_csm()
	if csm != null and csm.has_method(&"get_action_name"):
		return csm.call(&"get_action_name", player_index, base_action) as StringName
	return base_action


func _uses_mouse_aim() -> bool:
	if use_simulated_input or touch_controls_active:
		return false
	var csm := _get_csm()
	if csm != null and csm.has_method(&"shows_joypad_hints"):
		return not bool(csm.call(&"shows_joypad_hints", player_index))
	return _is_using_keyboard()


func _is_using_keyboard() -> bool:
	var csm := _get_csm()
	if csm != null and csm.has_method(&"is_slot_using_keyboard"):
		return bool(csm.call(&"is_slot_using_keyboard", player_index))
	return player_index == 0


func _get_active_joypad_id() -> int:
	var assigned := _get_assigned_joypad_id()
	if assigned >= 0:
		return assigned
	var csm := _get_csm()
	if csm != null and csm.has_method(&"shows_joypad_hints") and bool(csm.call(&"shows_joypad_hints", player_index)):
		var pads := Input.get_connected_joypads()
		if not pads.is_empty():
			return int(pads[0])
	return -1


func _get_assigned_joypad_id() -> int:
	var csm := _get_csm()
	if csm != null and csm.has_method(&"get_slot_joypad_id"):
		return int(csm.call(&"get_slot_joypad_id", player_index))
	return -1


## Whether hints on the screen should name joypad buttons for this player.
static func shows_joypad_hints(from: Node, index: int = 0) -> bool:
	var csm := from.get_tree().root.get_node_or_null(^"CoopSessionManager")
	return csm != null and csm.call(&"shows_joypad_hints", index)


func _get_csm() -> Node:
	if get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("CoopSessionManager")


func is_buffered(action: StringName) -> bool:
	return _buffers.get(action, 0.0) > 0.0


func consume_buffer(action: StringName) -> bool:
	if _buffers.get(action, 0.0) > 0.0:
		_buffers[action] = 0.0
		return true
	return false


## Holding light attack keeps swinging. Scripted input has to press for every swing.
func wants_repeat_attack() -> bool:
	if use_simulated_input or interact_ready:
		return false
	if _repeat_armed and not is_action_held(&"attack_light"):
		_repeat_armed = false
	return _repeat_armed


func is_action_held(action: StringName) -> bool:
	if use_simulated_input:
		return bool(_simulated_held.get(action, false))
	if touch_controls_active:
		return bool(_virtual_held.get(action, false))
	return Input.is_action_pressed(_resolve_action(action))


## Mobile virtual touch control methods
func set_virtual_move_input(input_vec: Vector2) -> void:
	_virtual_move = input_vec.limit_length(1.0)


func press_virtual_action(action: StringName) -> void:
	if _buffers.has(action):
		_press(action)
	_virtual_held[action] = true


func release_virtual_action(action: StringName) -> void:
	_virtual_held[action] = false


func clear_virtual_inputs() -> void:
	_virtual_move = Vector2.ZERO
	_virtual_held.clear()


## Test / AI helper methods
func set_simulated_move(world_dir: Vector3) -> void:
	use_simulated_input = true
	_simulated_move = Vector3(world_dir.x, 0.0, world_dir.z)


func press_simulated_action(action: StringName) -> void:
	use_simulated_input = true
	_press(action)
	_simulated_held[action] = true


func release_simulated_action(action: StringName) -> void:
	use_simulated_input = true
	_simulated_held[action] = false
