class_name ThornRiflemanAIController
extends Node
## Picks far sightlines for the Thorn-Rifleman and decides when it may line up a shot.

const RING_POINTS := 14
const FLOOR_PROBE_HEIGHT := 1.0
const SIGHT_HEIGHT := ThornRiflemanEnemy.MUZZLE_HEIGHT

var rifleman: ThornRiflemanEnemy


func setup(p_rifleman: ThornRiflemanEnemy) -> void:
	rifleman = p_rifleman


func is_engaged() -> bool:
	return rifleman != null and rifleman.sensor.is_aggroed and rifleman.sensor.has_valid_target()


func has_sightline_from(point: Vector3) -> bool:
	if not is_engaged():
		return false
	var lift := Vector3(0.0, SIGHT_HEIGHT, 0.0)
	return _is_clear(point + lift, rifleman.sensor.target.global_position + lift)


func should_start_aim() -> bool:
	if not is_engaged() or not rifleman.is_attack_ready():
		return false
	return rifleman.sensor.get_distance_to_target() <= rifleman.rail_data.max_range and has_sightline_from(rifleman.global_position)


## A Mirror-Lily that can bend this shot onto the player, or null for a straight shot.
func find_bank() -> MirrorLilyEnemy:
	if not is_engaged() or not rifleman.is_attack_ready():
		return null
	for node in rifleman.get_tree().get_nodes_in_group(MirrorLilyEnemy.MIRROR_GROUP):
		var lily := node as MirrorLilyEnemy
		if lily == null or rifleman.global_position.distance_to(lily.global_position) > rifleman.rail_data.max_range:
			continue
		if lily.ai.can_bank_for(rifleman) and (not has_sightline_from(rifleman.global_position) or randf() < lily.lily_data.bank_chance):
			return lily
	return null


func is_position_good() -> bool:
	if not is_engaged():
		return true
	var distance := rifleman.sensor.get_distance_to_target()
	return distance >= rifleman.rail_data.min_range and distance <= rifleman.rail_data.max_range and has_sightline_from(rifleman.global_position)


## Best reachable standing point around the player, or Vector3.INF if none is better than staying put.
func find_vantage_point() -> Vector3:
	if not is_engaged():
		return Vector3.INF
	var data := rifleman.rail_data
	var here := rifleman.global_position
	var target := rifleman.sensor.target.global_position
	var best := Vector3.INF
	var best_score := _score(here, here, target) + 1.0 if has_sightline_from(here) else -INF
	var start := randf() * TAU
	for radius: float in [data.preferred_range, data.preferred_range * 0.72, data.min_range + 0.4]:
		for i in range(RING_POINTS):
			var angle := start + TAU * float(i) / float(RING_POINTS)
			var point := target + Vector3(cos(angle), 0.0, sin(angle)) * radius
			point.y = here.y
			var score := _score(point, here, target)
			if score <= best_score or not _is_walkable(here, point, target) or not has_sightline_from(point):
				continue
			best = point
			best_score = score
	return best


func _score(point: Vector3, here: Vector3, target: Vector3) -> float:
	var data := rifleman.rail_data
	var score := -absf(point.distance_to(target) - data.preferred_range) - point.distance_to(here) * 0.30
	for node in rifleman.get_tree().get_nodes_in_group(&"enemies"):
		if node is ThornRiflemanEnemy and node != rifleman and not (node as EnemyBase).health.is_dead:
			score -= maxf(5.0 - (node as Node3D).global_position.distance_to(point), 0.0)
	return score


func _is_walkable(here: Vector3, point: Vector3, target: Vector3) -> bool:
	var closest := Geometry3D.get_closest_point_to_segment(target, here, point)
	var needed := minf(rifleman.rail_data.player_clearance, here.distance_to(target) * 0.8)
	if closest.distance_to(target) < needed:
		return false
	var knee := Vector3(0.0, 0.6, 0.0)
	var beyond := (point - here).normalized() * 0.9
	if not _is_clear(here + knee, point + knee + beyond):
		return false
	# There must be floor to stand on: rooms are not all rectangular.
	var probe := PhysicsRayQueryParameters3D.create(point + Vector3.UP * FLOOR_PROBE_HEIGHT, point + Vector3.DOWN * FLOOR_PROBE_HEIGHT, ThornRiflemanEnemy.WORLD_LAYER)
	return not _space().intersect_ray(probe).is_empty()


func _is_clear(from: Vector3, to: Vector3) -> bool:
	return _space().intersect_ray(PhysicsRayQueryParameters3D.create(from, to, ThornRiflemanEnemy.WORLD_LAYER)).is_empty()


func _space() -> PhysicsDirectSpaceState3D:
	return rifleman.get_world_3d().direct_space_state
