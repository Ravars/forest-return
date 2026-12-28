extends Node
## Debug-only free-look / photo-mode 3D camera owned by DevConsole.
## Works while the game is paused or in slow motion; stripped from Release and Web Demo builds.

var enabled: bool = false
var fly_speed: float = 12.0
var look_sensitivity: float = 0.004

var _console: Node = null
var _camera: Camera3D = null
var _prev_camera: Camera3D = null
var _start_transform: Transform3D = Transform3D.IDENTITY
var _yaw: float = 0.0
var _pitch: float = 0.0
var _dragging: bool = false


func setup(p_console: Node) -> void:
	_console = p_console


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	set_process_input(false)


func _exit_tree() -> void:
	set_enabled(false)
	if _camera != null and is_instance_valid(_camera):
		_camera.queue_free()
	_camera = null
	_prev_camera = null
	_console = null


func set_enabled(on: bool) -> void:
	if enabled == on:
		return
	enabled = on
	_dragging = false
	if enabled:
		var vp := get_viewport()
		var active := vp.get_camera_3d() if vp != null else null
		if active != null and active != _camera:
			_prev_camera = active
		if _camera == null or not is_instance_valid(_camera):
			_camera = Camera3D.new()
			_camera.name = "DevFreeCamera3D"
			_camera.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(_camera)
		if _prev_camera != null and is_instance_valid(_prev_camera):
			_camera.global_transform = _prev_camera.global_transform
			_camera.fov = _prev_camera.fov
			_camera.near = _prev_camera.near
			_camera.far = _prev_camera.far
			_camera.environment = _prev_camera.environment
		else:
			_camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 12.0, 12.0)).looking_at(Vector3.ZERO)
		_start_transform = _camera.global_transform
		_sync_angles_from_camera()
		_camera.make_current()
		set_process(true)
		set_process_input(true)
	else:
		set_process(false)
		set_process_input(false)
		if _prev_camera != null and is_instance_valid(_prev_camera) and _prev_camera.is_inside_tree():
			_prev_camera.make_current()
		elif _camera != null and is_instance_valid(_camera):
			_camera.current = false


func reset_view() -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	_camera.global_transform = _start_transform
	_sync_angles_from_camera()


func get_camera() -> Camera3D:
	return _camera


func _can_control() -> bool:
	if not enabled or _camera == null or not is_instance_valid(_camera):
		return false
	if _console == null:
		return true
	# Block fly keys while typing in the unpinned console; allow when console is closed or pinned.
	if bool(_console.get(&"is_open")) and not bool(_console.get(&"is_pinned")):
		return false
	return true


func _input(event: InputEvent) -> void:
	if not _can_control():
		_dragging = false
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _is_mouse_over_console(mb.position):
					return
				_dragging = true
				get_viewport().set_input_as_handled()
			elif _dragging:
				_dragging = false
				get_viewport().set_input_as_handled()
		elif mb.pressed and not _is_mouse_over_console(mb.position):
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				fly_speed = clampf(fly_speed * 1.2, 2.0, 60.0)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				fly_speed = clampf(fly_speed / 1.2, 2.0, 60.0)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * look_sensitivity
		_pitch = clampf(_pitch - mm.relative.y * look_sensitivity, -1.48, 1.48)
		_apply_angles()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_R:
			reset_view()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _can_control():
		return
	# Use real-time delta so flying feels smooth even in slow-motion or while paused.
	var real_dt := minf(delta / maxf(Engine.time_scale, 0.001), 0.05)
	var move := Vector3.ZERO
	var basis := _camera.global_transform.basis
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		move -= basis.z
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		move += basis.z
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		move -= basis.x
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		move += basis.x
	if Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE):
		move += Vector3.UP
	if Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_CTRL):
		move -= Vector3.UP
	if move.length_squared() > 0.0001:
		var mult := 1.0
		if Input.is_physical_key_pressed(KEY_SHIFT):
			mult = 2.5
		elif Input.is_physical_key_pressed(KEY_ALT):
			mult = 0.3
		_camera.global_position += move.normalized() * fly_speed * mult * real_dt


func _is_mouse_over_console(pos: Vector2) -> bool:
	if _console == null or not bool(_console.get(&"is_open")):
		return false
	var panel: Control = _console.get(&"_panel") as Control
	return panel != null and panel.visible and panel.get_global_rect().has_point(pos)


func _sync_angles_from_camera() -> void:
	var fwd := -_camera.global_transform.basis.z.normalized()
	_yaw = atan2(-fwd.x, -fwd.z)
	_pitch = clampf(asin(clampf(fwd.y, -0.99, 0.99)), -1.48, 1.48)


func _apply_angles() -> void:
	var rot := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	_camera.global_transform = Transform3D(rot, _camera.global_position)
