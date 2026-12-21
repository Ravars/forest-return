class_name IsometricFollowCamera
extends Camera3D
## Smooth isometric follow camera with trauma-based shake, directional punch,
## and micro-FOV kicks for heavy melee & dash game feel (Forest Return).

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(0.0, 12.5, 11.5)
@export_range(1.0, 20.0, 0.5) var follow_smoothness: float = 8.0

@export_group("Game Juice / Shake")
@export var shake_decay: float = 2.4
@export var max_shake_offset: Vector3 = Vector3(0.65, 0.45, 0.65)
@export var max_shake_roll_deg: float = 1.6
@export var punch_return_speed: float = 16.0
@export var fov_return_speed: float = 14.0

var _target: Node3D = null
var _trauma: float = 0.0
var _noise := FastNoiseLite.new()
var _noise_time: float = 0.0
var _punch_offset: Vector3 = Vector3.ZERO
var _base_fov: float = 44.0
var _fov_offset: float = 0.0


func _ready() -> void:
	add_to_group(&"main_camera")
	_base_fov = fov
	_noise.seed = randi()
	_noise.frequency = 0.22
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	if _target != null:
		global_position = _target.global_position + offset
		look_at(_target.global_position, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var desired := _target.global_position + offset
	global_position = global_position.lerp(desired, clampf(follow_smoothness * delta, 0.0, 1.0))


func _process(delta: float) -> void:
	# Compensate for Engine.time_scale so shake & punches remain crisp during hit-stop!
	var real_delta := delta / maxf(Engine.time_scale, 0.01) if Engine.time_scale < 0.99 else delta

	_punch_offset = _punch_offset.lerp(Vector3.ZERO, clampf(punch_return_speed * real_delta, 0.0, 1.0))
	_fov_offset = lerpf(_fov_offset, 0.0, clampf(fov_return_speed * real_delta, 0.0, 1.0))
	fov = _base_fov + _fov_offset

	if _target != null and is_instance_valid(_target):
		look_at(_target.global_position + _punch_offset * 0.35, Vector3.UP)

	var shake_local := Vector3.ZERO
	var roll_rad := 0.0
	if _trauma > 0.0:
		_trauma = maxf(_trauma - shake_decay * real_delta, 0.0)
		_noise_time += real_delta * 65.0
		var mag := _trauma * _trauma # Squared curve: heavy slams hit way harder than light taps.
		shake_local = Vector3(
			_noise.get_noise_2d(17.0, _noise_time) * max_shake_offset.x * mag,
			_noise.get_noise_2d(53.0, _noise_time) * max_shake_offset.y * mag,
			_noise.get_noise_2d(91.0, _noise_time) * max_shake_offset.z * mag
		)
		roll_rad = deg_to_rad(_noise.get_noise_2d(131.0, _noise_time) * max_shake_roll_deg * mag)

	h_offset = shake_local.x + _punch_offset.x
	v_offset = shake_local.y + _punch_offset.y
	if absf(roll_rad) > 0.0001:
		rotation.z = roll_rad


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func punch(direction: Vector3, strength: float = 0.35) -> void:
	if direction.length_squared() < 0.0001:
		return
	var dir := direction.normalized()
	_punch_offset += Vector3(dir.x, dir.y * 0.35, dir.z) * strength


func fov_kick(delta_fov: float) -> void:
	_fov_offset = clampf(_fov_offset + delta_fov, -6.0, 6.0)
