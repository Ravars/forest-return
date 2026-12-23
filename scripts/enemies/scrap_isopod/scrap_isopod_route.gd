class_name ScrapIsopodRoute
extends RefCounted
## Predicts the pinball path of the rolling shell so the floor telegraph shows the real ricochet.

const BALL_RADIUS := 0.48
const BALL_HEIGHT := 0.55
const MAX_LEG := 16.0
const WORLD_LAYER := 1
## A bank shot must pass at least this close to the player on its second leg.
const BANK_TOLERANCE := 0.8


## One straight leg: {"from", "to", "direction", "normal"}; `normal` is zero when no wall was met.
static func trace_leg(body: CollisionObject3D, from: Vector3, direction: Vector3) -> Dictionary:
	var space := body.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = BALL_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = WORLD_LAYER
	query.exclude = [body.get_rid()]
	query.transform = Transform3D(Basis.IDENTITY, from + Vector3(0.0, BALL_HEIGHT, 0.0))
	query.motion = direction * MAX_LEG
	var fractions := space.cast_motion(query)
	var to := from + direction * MAX_LEG * fractions[0]
	var normal := Vector3.ZERO
	if fractions[1] < 1.0:
		query.transform.origin = from + direction * (MAX_LEG * fractions[1] + 0.02) + Vector3(0.0, BALL_HEIGHT, 0.0)
		query.motion = Vector3.ZERO
		var rest := space.get_rest_info(query)
		if not rest.is_empty():
			normal = Vector3(rest["normal"].x, 0.0, rest["normal"].z).normalized()
	return {"from": from, "to": to, "direction": direction, "normal": normal}


## The first leg and, when it meets a wall, the ricochet after it.
static func trace(body: CollisionObject3D, from: Vector3, direction: Vector3) -> Array[Dictionary]:
	var legs: Array[Dictionary] = [trace_leg(body, from, direction)]
	var normal: Vector3 = legs[0]["normal"]
	if normal.length_squared() > 0.5:
		legs.append(trace_leg(body, legs[0]["to"], direction.bounce(normal).normalized()))
	return legs


## Direction whose ricochet passes the target, or Vector3.ZERO. With `near` set only that neighbourhood is searched.
static func find_bank_shot(body: CollisionObject3D, from: Vector3, target: Vector3, near: Vector3 = Vector3.ZERO) -> Vector3:
	var refine := near.length_squared() > 0.5
	var base := near if refine else (target - from)
	base.y = 0.0
	if base.length_squared() < 0.01:
		return Vector3.ZERO
	base = base.normalized()
	var steps := 12 if refine else 36
	var span := deg_to_rad(18.0) if refine else TAU
	var best := Vector3.ZERO
	var best_miss := BANK_TOLERANCE
	for i in range(steps):
		var direction := base.rotated(Vector3.UP, (float(i) / float(steps) - 0.5) * span)
		var legs := trace(body, from, direction)
		if legs.size() < 2:
			continue
		var first: float = legs[0]["from"].distance_to(legs[0]["to"])
		if first < 1.5 or first > 11.0:
			continue
		# Reject routes that already run over the player on the way to the wall: that is a direct shot.
		if _miss(legs[0], target) < 1.2:
			continue
		var miss := _miss(legs[1], target)
		if miss < best_miss:
			best_miss = miss
			best = direction
	return best


static func _miss(leg: Dictionary, target: Vector3) -> float:
	var flat := Vector3(target.x, leg["from"].y, target.z)
	return flat.distance_to(Geometry3D.get_closest_point_to_segment(flat, leg["from"], leg["to"]))
