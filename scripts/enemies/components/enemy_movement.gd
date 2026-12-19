class_name EnemyMovement
extends Node
## Dedicated locomotion component for enemies.
## Separates steering, pack separation, facing rotation, gravity, impulses,
## and CharacterBody3D physics from AI decision-making.

var body: CharacterBody3D
var stats: EnemyStats

var _desired_horizontal_velocity: Vector3 = Vector3.ZERO
var _desired_accel_multiplier: float = 1.0
var _impulse_velocity: Vector3 = Vector3.ZERO
var _impulse_friction: float = 18.0
var _use_gravity: bool = true


func setup(p_body: CharacterBody3D, p_stats: EnemyStats) -> void:
	body = p_body
	stats = p_stats


func set_use_gravity(enabled: bool) -> void:
	_use_gravity = enabled


func set_move_direction(direction: Vector3, speed_multiplier: float = 1.0, accel_multiplier: float = 1.0) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() > 0.0001:
		flat = flat.normalized()
	var speed := (stats.move_speed if stats else 4.0) * speed_multiplier
	_desired_horizontal_velocity = flat * speed
	_desired_accel_multiplier = maxf(accel_multiplier, 0.1)


func stop_horizontal() -> void:
	_desired_horizontal_velocity = Vector3.ZERO
	_desired_accel_multiplier = 1.0


func halt_immediately() -> void:
	_desired_horizontal_velocity = Vector3.ZERO
	_impulse_velocity = Vector3.ZERO
	if body:
		body.velocity.x = 0.0
		body.velocity.z = 0.0


func apply_impulse(horizontal_velocity: Vector3, vertical_velocity: float = 0.0, friction: float = 12.0) -> void:
	_impulse_velocity = Vector3(horizontal_velocity.x, 0.0, horizontal_velocity.z)
	_impulse_friction = maxf(friction, 0.1)
	if body and not is_zero_approx(vertical_velocity):
		body.velocity.y = vertical_velocity


func apply_knockback(direction: Vector3, force: float, friction: float = 16.0) -> void:
	var resistance := stats.knockback_resistance if stats else 0.0
	var scaled_force := force * (1.0 - clampf(resistance, 0.0, 0.95))
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	apply_impulse(flat.normalized() * scaled_force, 0.0, friction)


func face_direction(direction: Vector3, delta: float, turn_multiplier: float = 1.0) -> void:
	if body == null:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	# In Godot, -Z is forward. atan2(-x, -z) yields the Y rotation facing `flat`.
	var target_yaw := atan2(-flat.x, -flat.z)
	var rate := (stats.turn_speed if stats else 10.0) * turn_multiplier
	body.rotation.y = lerp_angle(body.rotation.y, target_yaw, clampf(rate * delta, 0.0, 1.0))


func face_position(world_pos: Vector3, delta: float, turn_multiplier: float = 1.0) -> void:
	if body == null:
		return
	face_direction(world_pos - body.global_position, delta, turn_multiplier)


func get_forward() -> Vector3:
	if body == null:
		return Vector3.FORWARD
	var fwd := -body.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD


func compute_pack_separation(enemy_group: StringName = &"enemies") -> Vector3:
	if body == null or stats == null or stats.separation_radius <= 0.0:
		return Vector3.ZERO
	var tree := body.get_tree()
	if tree == null:
		return Vector3.ZERO

	var radius_sq := stats.separation_radius * stats.separation_radius
	var push := Vector3.ZERO
	for node in tree.get_nodes_in_group(enemy_group):
		if node == body or not (node is Node3D):
			continue
		var diff := body.global_position - (node as Node3D).global_position
		diff.y = 0.0
		var dist_sq := diff.length_squared()
		if dist_sq > 0.0001 and dist_sq < radius_sq:
			var dist := sqrt(dist_sq)
			var strength := (stats.separation_radius - dist) / stats.separation_radius
			push += (diff / dist) * strength

	return push * stats.separation_weight


func step_physics(delta: float) -> void:
	if body == null:
		return

	var accel := stats.acceleration if stats else 18.0
	var fric := stats.friction if stats else 16.0
	var grav := stats.gravity if stats else 24.0

	var current_horiz := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if _impulse_velocity.length_squared() > 0.001:
		current_horiz = _impulse_velocity
		_impulse_velocity = _impulse_velocity.move_toward(Vector3.ZERO, _impulse_friction * delta)
	else:
		var rate := (accel * _desired_accel_multiplier) if _desired_horizontal_velocity.length_squared() > 0.001 else fric
		current_horiz = current_horiz.move_toward(_desired_horizontal_velocity, rate * delta)

	body.velocity.x = current_horiz.x
	body.velocity.z = current_horiz.z

	if _use_gravity:
		if not body.is_on_floor():
			body.velocity.y -= grav * delta
		elif body.velocity.y < 0.0:
			body.velocity.y = 0.0

	body.move_and_slide()


## Returns true if the last move_and_slide() struck a solid wall/pillar opposing `direction`.
func has_hit_wall_along(direction: Vector3, min_dot: float = 0.45, wall_layer_mask: int = 1) -> bool:
	return get_wall_collision_normal(direction, min_dot, wall_layer_mask).length_squared() > 0.0001


## Returns the horizontal normal of the first solid wall/pillar opposing `direction`, or Vector3.ZERO.
func get_wall_collision_normal(direction: Vector3, min_dot: float = 0.25, wall_layer_mask: int = 1) -> Vector3:
	if body == null:
		return Vector3.ZERO
	var flat_dir := Vector3(direction.x, 0.0, direction.z)
	if flat_dir.length_squared() < 0.0001:
		return Vector3.ZERO
	flat_dir = flat_dir.normalized()

	for i in range(body.get_slide_collision_count()):
		var col := body.get_slide_collision(i)
		var normal := col.get_normal()
		# Ignore floor/ceiling normals.
		if absf(normal.y) > 0.5:
			continue
		var collider := col.get_collider()
		if collider is CollisionObject3D:
			if ((collider as CollisionObject3D).collision_layer & wall_layer_mask) == 0:
				continue
		var flat_normal := Vector3(normal.x, 0.0, normal.z)
		if flat_normal.length_squared() < 0.0001:
			continue
		flat_normal = flat_normal.normalized()
		if (-flat_dir).dot(flat_normal) >= min_dot:
			return flat_normal
	return Vector3.ZERO
