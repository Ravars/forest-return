class_name BroodHopperAIController
extends Node
## Dedicated AI decision and hit-reaction controller for 11 — The Brood-Hopper.

var hopper: BroodHopperEnemy


func setup(p_hopper: BroodHopperEnemy) -> void:
	hopper = p_hopper


func should_pursue() -> bool:
	return hopper != null and hopper.sensor.is_aggroed and hopper.sensor.has_valid_target()


func should_tongue_snap() -> bool:
	if not should_pursue() or not hopper.is_tongue_ready():
		return false
	return hopper.sensor.get_distance_to_target() <= hopper.spawn_data.tongue_trigger_range


func should_leap_spawn() -> bool:
	if not should_pursue() or not hopper.is_attack_ready():
		return false
	var dist := hopper.sensor.get_distance_to_target()
	return dist <= hopper.spawn_data.leap_trigger_range and dist > hopper.spawn_data.tongue_trigger_range


func should_stationary_spawn() -> bool:
	if not should_pursue() or not hopper.is_attack_ready():
		return false
	return hopper.sensor.get_distance_to_target() > hopper.spawn_data.leap_trigger_range


func compute_hop_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := hopper.sensor.get_direction_to_target()
	var right := Vector3(-to_target.z, 0.0, to_target.x)
	var combined := to_target * 0.55 + right * 0.6 + hopper.movement.compute_pack_separation()
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func route_hit_reaction(hit_data: HitData) -> void:
	if hopper == null or hopper.health.is_dead:
		return
	var current := hopper.state_machine.current_state
	if current == null:
		return

	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= hopper.stats.poise_threshold
	if is_heavy and current.can_be_interrupted_by_heavy_hit():
		hopper.state_machine.transition_to(&"Stagger_Flip", {"hit_data": hit_data})
	elif current.can_be_interrupted_by_light_hit():
		hopper.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})
