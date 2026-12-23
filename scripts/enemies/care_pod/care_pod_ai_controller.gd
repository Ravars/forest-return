class_name CarePodAIController
extends Node
## Dedicated AI decision, safe-corner hop targeting, and hit-reaction controller
## for The Care-Pod.

@export var wall_mask: int = 1 # World layer

var pod: CarePodEnemy
var reposition_timer: float = 5.5
var queued_evade_hop: bool = false
var evade_hops: int = 0
var _calm_time: float = 0.0


func setup(p_pod: CarePodEnemy) -> void:
	pod = p_pod
	reset_reposition_timer()


func reset_reposition_timer() -> void:
	if pod != null and pod.nova_attack != null:
		reposition_timer = pod.nova_attack.reposition_interval


func tick_reposition_timer(delta: float) -> void:
	if reposition_timer > 0.0:
		reposition_timer = maxf(reposition_timer - delta, 0.0)


## Counts hops made to get away from the player; standing in peace for a while clears the count.
func note_hop() -> void:
	_calm_time = 0.0
	if queued_evade_hop or is_player_too_close():
		evade_hops += 1


func tick_calm(delta: float) -> void:
	_calm_time += delta
	if _calm_time >= pod.nova_attack.hop_chain_reset:
		evade_hops = 0


func reset_hop_chain() -> void:
	evade_hops = 0
	_calm_time = 0.0
	queued_evade_hop = false


func is_out_of_steam() -> bool:
	return evade_hops >= pod.nova_attack.evade_hops_before_steam_out


## Two pods never hiss at the same time, so their seed lines stay readable.
func has_nova_turn() -> bool:
	for node in pod.get_tree().get_nodes_in_group(&"enemies"):
		var other := node as CarePodEnemy
		if other != null and other != pod and other.state_machine.get_current_state_name() in [&"Nova_PlantWindup", &"Nova_Burst"]:
			return false
	return true


func is_player_too_close() -> bool:
	if pod == null or not pod.sensor.has_valid_target():
		return false
	return pod.sensor.get_distance_to_target() <= pod.nova_attack.evade_trigger_range


func should_evade_hop() -> bool:
	if pod == null or not pod.sensor.is_aggroed or not pod.sensor.has_valid_target():
		return false
	return queued_evade_hop or is_player_too_close() or reposition_timer <= 0.0


func should_start_nova() -> bool:
	if pod == null or not pod.sensor.is_aggroed or not pod.sensor.has_valid_target():
		return false
	if not pod.is_attack_ready() or not has_nova_turn():
		return false
	return pod.sensor.get_distance_to_target() <= pod.nova_attack.trigger_range


func pick_hop_target_position() -> Vector3:
	if pod == null:
		return Vector3.ZERO
	var away := -pod.sensor.get_direction_to_target()
	if away.length_squared() < 0.0001:
		away = -pod.movement.get_forward()

	# Try directly away first, then angled side escapes if blocked by a wall.
	var candidate_angles: Array[float] = [0.0, 0.65, -0.65, 1.35, -1.35, PI]
	var desired_dist := pod.nova_attack.hop_distance
	var space := pod.get_world_3d().direct_space_state
	var best_pos := pod.global_position
	var best_dist := -1.0

	for ang in candidate_angles:
		var dir := away.rotated(Vector3.UP, ang).normalized()
		var candidate := pod.global_position + dir * desired_dist
		if space != null:
			var from := pod.global_position + Vector3(0.0, 0.6, 0.0)
			var to := candidate + Vector3(0.0, 0.6, 0.0)
			var query := PhysicsRayQueryParameters3D.create(from, to, wall_mask, [pod.get_rid()])
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"]
				# Pull back 0.85m from the wall so the tripod lands cleanly inside the room.
				var safe_dist := maxf(pod.global_position.distance_to(Vector3(hit_pos.x, pod.global_position.y, hit_pos.z)) - 0.85, 0.5)
				candidate = pod.global_position + dir * safe_dist

		var achieved := pod.global_position.distance_to(candidate)
		if achieved > best_dist:
			best_dist = achieved
			best_pos = candidate
		if achieved >= desired_dist * 0.85:
			break

	return Vector3(best_pos.x, pod.global_position.y, best_pos.z)


func route_hit_reaction(hit_data: HitData) -> void:
	if pod == null or pod.health.is_dead:
		return
	var current := pod.state_machine.current_state
	if current == null:
		return

	if hit_data.is_heavy() and current.can_be_interrupted_by_heavy_hit():
		queued_evade_hop = true
		pod.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data, "heavy": true}, true)
		return

	if current.can_be_interrupted_by_light_hit():
		if is_player_too_close():
			queued_evade_hop = true
		pod.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data, "heavy": false}, true)
