class_name VialHaulerAIController
extends Node
## Dedicated AI decision and hit-reaction controller for 09 — The Vial-Hauler.
## Maintains mid-long lobbing range, retreats while protecting its rear flask rack,
## and triggers RackExplode_Stagger on heavy back-hits.

var hauler: VialHaulerEnemy


func setup(p_hauler: VialHaulerEnemy) -> void:
	hauler = p_hauler


func should_pursue() -> bool:
	return hauler != null and hauler.sensor.is_aggroed and hauler.sensor.has_valid_target()


func should_retreat() -> bool:
	if not should_pursue() or hauler.is_rack_broken:
		return false
	return hauler.sensor.get_distance_to_target() < hauler.salvo_data.retreat_distance


func should_start_salvo() -> bool:
	if not should_pursue() or hauler.is_rack_broken or not hauler.is_attack_ready():
		return false
	var dist := hauler.sensor.get_distance_to_target()
	return dist <= hauler.salvo_data.max_throw_range


func compute_strut_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := hauler.sensor.get_direction_to_target()
	var dist := hauler.sensor.get_distance_to_target()
	var desired := Vector3.ZERO
	if dist > hauler.salvo_data.preferred_distance + 1.2:
		desired = to_target
	elif dist < hauler.salvo_data.preferred_distance - 1.2:
		desired = -to_target * 0.7
	else:
		desired = Vector3(-to_target.z, 0.0, to_target.x) * 0.65

	var sep := hauler.movement.compute_pack_separation()
	var combined := desired + sep
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func compute_retreat_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var away := -hauler.sensor.get_direction_to_target()
	var side := Vector3(-away.z, 0.0, away.x) * 0.35
	var combined := away + side + hauler.movement.compute_pack_separation() * 0.5
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else away


func route_hit_reaction(hit_data: HitData) -> void:
	if hauler == null or hauler.health.is_dead:
		return
	var current := hauler.state_machine.current_state
	if current == null:
		return

	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= hauler.stats.poise_threshold
	# Critical Back-Hit: Heavy strike to the rear wire rack shatters bottles & damages nearby enemies!
	if not hauler.is_rack_broken and is_heavy and hauler.is_hit_from_rear(hit_data):
		hauler.state_machine.transition_to(&"RackExplode_Stagger", {"hit_data": hit_data})
		return

	if current.can_be_interrupted_by_light_hit():
		hauler.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})
