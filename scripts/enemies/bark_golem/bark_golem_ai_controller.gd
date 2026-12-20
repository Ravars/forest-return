class_name BarkGolemAIController
extends Node
## Dedicated AI decision and hit-reaction controller for 08 — The Bark-Golem.
## Advances keeping its wooden slab-shield forward, selects Overhead Slam vs anti-flank
## ShieldBash_Swipe, and routes Strong Heavy hits into ShieldBreak_Stagger.

var golem: BarkGolemEnemy


func setup(p_golem: BarkGolemEnemy) -> void:
	golem = p_golem


func should_pursue() -> bool:
	return golem != null and golem.sensor.is_aggroed and golem.sensor.has_valid_target()


func should_start_slam() -> bool:
	if not should_pursue() or not golem.is_attack_ready():
		return false
	var dist := golem.sensor.get_distance_to_target()
	return dist <= golem.combat_data.slam_trigger_range


func should_start_shield_bash() -> bool:
	if not should_pursue() or not golem.is_bash_ready():
		return false
	var dist := golem.sensor.get_distance_to_target()
	return dist <= golem.combat_data.bash_trigger_range


func compute_stomp_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := golem.sensor.get_direction_to_target()
	var sep := golem.movement.compute_pack_separation()
	var combined := to_target + sep
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func route_hit_reaction(hit_data: HitData) -> void:
	if golem == null or golem.health.is_dead:
		return
	var current := golem.state_machine.current_state
	if current == null:
		return

	var st_name := golem.state_machine.get_current_state_name()
	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= golem.stats.poise_threshold

	# Strong Form Heavy attack shatters the wooden shield guard -> ShieldBreak_Stagger -> Stagger_ExposedLoop!
	if is_heavy and st_name in [&"Idle", &"Move_Stomp", &"Block_Hit", &"Slam_Windup"]:
		golem.shield_broken.emit()
		golem.state_machine.transition_to(&"ShieldBreak_Stagger", {"hit_data": hit_data})
		return

	# Unblocked flank/back hit or recovery hit triggers Hit_React (never interrupts Stagger_ExposedLoop)
	if current.can_be_interrupted_by_light_hit():
		golem.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})
