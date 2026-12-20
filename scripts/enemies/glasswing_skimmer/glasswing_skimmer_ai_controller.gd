class_name GlasswingSkimmerAIController
extends Node
## Dedicated AI decision and hit-reaction controller for 12 — The Glasswing Skimmer.

var skimmer: GlasswingSkimmerEnemy


func setup(p_skimmer: GlasswingSkimmerEnemy) -> void:
	skimmer = p_skimmer


func should_pursue() -> bool:
	return skimmer != null and skimmer.sensor.is_aggroed and skimmer.sensor.has_valid_target()


func should_dive_sting() -> bool:
	if not should_pursue() or not skimmer.is_dive_ready():
		return false
	return skimmer.sensor.get_distance_to_target() <= skimmer.combat_data.dive_trigger_range


func should_aim_volley() -> bool:
	if not should_pursue() or not skimmer.is_attack_ready():
		return false
	var dist := skimmer.sensor.get_distance_to_target()
	return dist <= skimmer.combat_data.volley_max_range and dist > skimmer.combat_data.dive_trigger_range


func compute_strafe_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := skimmer.sensor.get_direction_to_target()
	var dist := skimmer.sensor.get_distance_to_target()
	var right := Vector3(-to_target.z, 0.0, to_target.x)
	var radial := Vector3.ZERO
	if dist > 9.0:
		radial = to_target * 0.7
	elif dist < 5.5:
		radial = -to_target * 0.7
	var combined := radial + right * 0.8 + skimmer.movement.compute_pack_separation()
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else right


func route_hit_reaction(hit_data: HitData) -> void:
	if skimmer == null or skimmer.health.is_dead:
		return
	var current := skimmer.state_machine.current_state
	if current == null:
		return
	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= skimmer.stats.poise_threshold
	if is_heavy and current.can_be_interrupted_by_heavy_hit():
		skimmer.state_machine.transition_to(&"Stagger_Flutter", {"hit_data": hit_data})
	elif current.can_be_interrupted_by_light_hit():
		skimmer.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})
