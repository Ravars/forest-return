class_name MulchSpitterAIController
extends Node
## Dedicated AI decision, kiting, predictive aiming, and hit-routing controller
## for The Mulch-Spitter.

var spitter: MulchSpitterEnemy


func setup(p_spitter: MulchSpitterEnemy) -> void:
	spitter = p_spitter


func should_pursue() -> bool:
	return spitter != null and spitter.sensor.is_aggroed and spitter.sensor.has_valid_target()


func get_locomotion_state_name() -> StringName:
	if spitter != null and spitter.is_dome_broken:
		return &"Move_GroundedHobble"
	return &"Move_Glide"


func should_retreat() -> bool:
	if not should_pursue() or spitter.is_dome_broken:
		return false
	return spitter.sensor.get_distance_to_target() < spitter.lob_attack.retreat_trigger_range


func should_start_lob() -> bool:
	if not should_pursue() or not spitter.is_attack_ready():
		return false
	return spitter.sensor.get_distance_to_target() <= spitter.lob_attack.trigger_range


func compute_reposition_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := spitter.sensor.get_direction_to_target()
	var dist := spitter.sensor.get_distance_to_target()
	var desired := Vector3.ZERO

	if dist > spitter.lob_attack.optimal_max_range:
		desired = to_target
	elif dist < spitter.lob_attack.optimal_min_range and not spitter.is_dome_broken:
		desired = -to_target
	else:
		# Gentle lateral strafe inside optimal range.
		desired = to_target.rotated(Vector3.UP, PI * 0.5)

	var combined := desired + spitter.movement.compute_pack_separation()
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else desired


func predict_target_landing_position() -> Vector3:
	if not spitter.sensor.has_valid_target():
		return spitter.global_position + spitter.movement.get_forward() * 5.0
	var target_pos := spitter.sensor.target.global_position
	var lead := spitter.get_estimated_target_velocity() * spitter.lob_attack.prediction_lead_seconds
	return Vector3(target_pos.x + lead.x, spitter.global_position.y, target_pos.z + lead.z)


func route_hit_reaction(hit_data: HitData) -> void:
	if spitter == null or spitter.health.is_dead:
		return
	var current := spitter.state_machine.current_state
	if current == null:
		return

	# Strong / Heavy dome-shattering strike breaks the glass dome immediately if intact.
	if not spitter.is_dome_broken and hit_data.is_heavy():
		spitter.trigger_dome_break_stagger(hit_data)
		return

	# Non-break hit triggers buoy Hit_React during interruptible states.
	if current.can_be_interrupted_by_light_hit():
		spitter.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data}, true)
