class_name PlayerMovement
extends Node
## Dedicated locomotion & physics component for the Player.
## Handles velocity, dash/lunge impulses, facing rotation, gravity,
## and hazard slow multipliers (e.g. AcidMossPuddle).

## Raised by charms bought during the run.
var speed_bonus: float = 0.0
var body: CharacterBody3D
var stats: PlayerStats

var _desired_horizontal_velocity: Vector3 = Vector3.ZERO
var _desired_accel_multiplier: float = 1.0
var _impulse_velocity: Vector3 = Vector3.ZERO
var _impulse_friction: float = 18.0
var _slow_sources: Dictionary = {} # source -> slow_multiplier


func setup(p_body: CharacterBody3D, p_stats: PlayerStats) -> void:
	body = p_body
	stats = p_stats


func apply_slow(slow_multiplier: float, source: Object) -> void:
	_slow_sources[source] = clampf(slow_multiplier, 0.1, 1.0)


func remove_slow(source: Object) -> void:
	_slow_sources.erase(source)


func get_effective_slow_multiplier() -> float:
	var lowest := 1.0
	var stale: Array = []
	for src in _slow_sources.keys():
		if not is_instance_valid(src):
			stale.append(src)
			continue
		lowest = minf(lowest, float(_slow_sources[src]))
	for s in stale:
		_slow_sources.erase(s)
	return lowest


func set_move_direction(direction: Vector3, speed_multiplier: float = 1.0, accel_multiplier: float = 1.0) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() > 0.0001:
		flat = flat.normalized()
	var base_speed := stats.move_speed if stats != null else 5.4
	var effective_speed := base_speed * (1.0 + speed_bonus) * speed_multiplier * get_effective_slow_multiplier()
	_desired_horizontal_velocity = flat * effective_speed
	_desired_accel_multiplier = maxf(accel_multiplier, 0.1)


func stop_horizontal() -> void:
	_desired_horizontal_velocity = Vector3.ZERO
	_desired_accel_multiplier = 1.0


func halt_immediately() -> void:
	_desired_horizontal_velocity = Vector3.ZERO
	_impulse_velocity = Vector3.ZERO
	if body != null:
		body.velocity.x = 0.0
		body.velocity.z = 0.0


func apply_impulse(horizontal_velocity: Vector3, vertical_velocity: float = 0.0, friction: float = 16.0) -> void:
	_impulse_velocity = Vector3(horizontal_velocity.x, 0.0, horizontal_velocity.z)
	_impulse_friction = maxf(friction, 0.1)
	if body != null and not is_zero_approx(vertical_velocity):
		body.velocity.y = vertical_velocity


## Plants feet at the end of a dash or lunge by capping residual slide speed and raising ground friction.
func brake_impulse(brake_friction: float = 60.0, max_residual_speed: float = 1.5) -> void:
	_impulse_friction = maxf(brake_friction, 1.0)
	if _impulse_velocity.length() > max_residual_speed:
		_impulse_velocity = _impulse_velocity.normalized() * max_residual_speed


func apply_knockback(direction: Vector3, force: float, friction: float = 18.0) -> void:
	var resistance := stats.knockback_resistance if stats != null else 0.0
	var scaled := force * (1.0 - clampf(resistance, 0.0, 0.95))
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	apply_impulse(flat.normalized() * scaled, 0.0, friction)


func face_direction(direction: Vector3, delta: float, turn_multiplier: float = 1.0) -> void:
	if body == null:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-flat.x, -flat.z)
	var rate := (stats.turn_speed if stats != null else 14.0) * turn_multiplier
	body.rotation.y = lerp_angle(body.rotation.y, target_yaw, clampf(rate * delta, 0.0, 1.0))


func snap_face_direction(direction: Vector3) -> void:
	if body == null:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	body.rotation.y = atan2(-flat.x, -flat.z)


func get_forward() -> Vector3:
	if body == null:
		return Vector3.FORWARD
	var fwd := -body.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD


func step_physics(delta: float) -> void:
	if body == null:
		return

	var accel := stats.acceleration if stats != null else 28.0
	var fric := stats.friction if stats != null else 26.0
	var grav := stats.gravity if stats != null else 24.0

	var current_horiz := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if _impulse_velocity.length_squared() > 0.001:
		current_horiz = _impulse_velocity
		_impulse_velocity = _impulse_velocity.move_toward(Vector3.ZERO, _impulse_friction * delta)
	else:
		var rate := (accel * _desired_accel_multiplier) if _desired_horizontal_velocity.length_squared() > 0.001 else fric
		current_horiz = current_horiz.move_toward(_desired_horizontal_velocity, rate * delta)

	body.velocity.x = current_horiz.x
	body.velocity.z = current_horiz.z

	if not body.is_on_floor():
		body.velocity.y -= grav * delta
	elif body.velocity.y < 0.0:
		body.velocity.y = 0.0

	body.move_and_slide()
