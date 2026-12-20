class_name PitcherMortarAIController
extends Node
## Dedicated AI decision and hit-reaction controller for 10 — The Pitcher-Mortar.
## Anchored turret: turns to aim at target, chooses single Mortar shot vs TripleLob_Barrage,
## and routes Heavy hits into Stagger_LidSnap to interrupt shots.

var mortar: PitcherMortarEnemy


func setup(p_mortar: PitcherMortarEnemy) -> void:
	mortar = p_mortar


func has_active_target() -> bool:
	return mortar != null and mortar.sensor.is_aggroed and mortar.sensor.has_valid_target()


func is_aligned_with_target(min_dot: float = 0.85) -> bool:
	if not has_active_target():
		return false
	var fwd := mortar.movement.get_forward()
	var to_target := mortar.sensor.get_direction_to_target()
	if to_target.length_squared() < 0.0001:
		return true
	return fwd.dot(to_target) >= min_dot


func should_start_artillery() -> bool:
	if not has_active_target() or not mortar.is_attack_ready():
		return false
	return mortar.sensor.get_distance_to_target() <= mortar.artillery_data.artillery_max_range


func route_hit_reaction(hit_data: HitData) -> void:
	if mortar == null or mortar.health.is_dead:
		return
	var current := mortar.state_machine.current_state
	if current == null:
		return

	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= mortar.stats.poise_threshold
	if is_heavy and current.can_be_interrupted_by_heavy_hit():
		mortar.lid_snapped_shut.emit()
		mortar.state_machine.transition_to(&"Stagger_LidSnap", {"hit_data": hit_data})
		return

	if current.can_be_interrupted_by_light_hit():
		mortar.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})
