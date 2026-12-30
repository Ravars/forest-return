class_name EnemyMovement
extends Node
## Dedicated locomotion component for enemies.
## Separates steering, pack separation, facing rotation, gravity, impulses,
## and CharacterBody3D physics from AI decision-making.

const COVER_LOOK_AHEAD := 2.0
const COVER_MEMORY_FRAMES := 20
## World plus the invisible pit rims (layer 9): seen by the probe, never collided with.
const COVER_PROBE_MASK := 1 | 256 | EnemyBase.HOLE_LAYER

var body: CharacterBody3D
var stats: EnemyStats

var _desired_horizontal_velocity: Vector3 = Vector3.ZERO
var _desired_accel_multiplier: float = 1.0
var _impulse_velocity: Vector3 = Vector3.ZERO
var _impulse_friction: float = 18.0
var _use_gravity: bool = true
var _avoid_side: float = 0.0
var _avoid_push := Vector3.ZERO
var _avoid_frame: int = 0
var _impulse_from_hit: bool = false
var _slow_sources: Dictionary = {} # source instance id -> multiplier


func setup(p_body: CharacterBody3D, p_stats: EnemyStats) -> void:
	body = p_body
	stats = p_stats


## Slows walking, not lunges or knockback. Of several sources only the strongest counts.
func apply_slow(slow_multiplier: float, source: Object) -> void:
	_slow_sources[source.get_instance_id()] = clampf(slow_multiplier, 0.1, 1.0)


func remove_slow(source: Object) -> void:
	_slow_sources.erase(source.get_instance_id())


func get_slow_multiplier() -> float:
	var lowest := 1.0
	for value: float in _slow_sources.values():
		lowest = minf(lowest, value)
	return lowest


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
	_impulse_from_hit = false
	if body and not is_zero_approx(vertical_velocity):
		body.velocity.y = vertical_velocity


## True while a hit is still throwing the enemy (its own lunges do not count).
func is_being_knocked_back() -> bool:
	return _impulse_from_hit and _impulse_velocity.length_squared() > 1.0


func apply_knockback(direction: Vector3, force: float, friction: float = 16.0) -> void:
	var resistance := stats.knockback_resistance if stats else 0.0
	var scaled_force := force * (1.0 - clampf(resistance, 0.0, 0.95))
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	apply_impulse(flat.normalized() * scaled_force, 0.0, friction)
	_impulse_from_hit = true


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

	return push * stats.separation_weight + compute_cover_avoidance()


## Sideways push that walks the enemy around pillars and crates standing in its path.
func compute_cover_avoidance() -> Vector3:
	var heading := _desired_horizontal_velocity
	if body == null or not body.is_inside_tree() or heading.length_squared() < 0.01:
		_avoid_side = 0.0
		return Vector3.ZERO
	heading = heading.normalized()
	var origin := body.global_position + Vector3(0.0, 0.55, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + heading * COVER_LOOK_AHEAD, COVER_PROBE_MASK)
	query.exclude = [body.get_rid()]
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	var now := Engine.get_physics_frames()
	if hit.is_empty() or not _is_obstacle(hit["collider"] as Node):
		# Turning sideways makes the probe miss: keep going, or wide cover traps it.
		if not is_zero_approx(_avoid_side) and now - _avoid_frame <= COVER_MEMORY_FRAMES:
			return _avoid_push * 0.8
		_avoid_side = 0.0
		return Vector3.ZERO
	var side := heading.cross(Vector3.UP)
	if is_zero_approx(_avoid_side):
		# Keep one side until the way is clear, so it never dithers in front of the obstacle.
		_avoid_side = 1.0 if side.dot(origin - _obstacle_centre(hit)) >= 0.0 else -1.0
		_avoid_push = Vector3.ZERO
	elif _avoid_push.dot(side) * _avoid_side < 0.0:
		_avoid_side = -_avoid_side # The heading swung round; the way it was going has not.
	_avoid_frame = now
	var closeness := 1.0 - origin.distance_to(hit["position"]) / COVER_LOOK_AHEAD
	_avoid_push = side * _avoid_side * (0.8 + 1.8 * closeness)
	return _avoid_push


func _is_obstacle(node: Node) -> bool:
	return node.is_in_group(&"cover") or node.is_in_group(&"open_hole")


## Middle of the shape in the way, so the nearer end is chosen.
func _obstacle_centre(hit: Dictionary) -> Vector3:
	var collider := hit["collider"] as CollisionObject3D
	if collider == null:
		return hit["position"]
	var shape := collider.shape_owner_get_owner(collider.shape_find_owner(hit["shape"])) as Node3D
	return shape.global_position if shape != null else collider.global_position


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
		current_horiz = current_horiz.move_toward(_desired_horizontal_velocity * get_slow_multiplier(), rate * delta)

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
