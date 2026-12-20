class_name PrunerAIController
extends Node
## Dedicated AI decision and hit-reaction controller for The Pruner (Floor 2 Assassin / Dasher).
## Manages predatory flanking stalk, QuickSnip anti-crowding melee, diagonal Backstep spacing,
## and Double-Snap Dash-Slash engagement.

@export var line_of_sight_mask: int = 1 # World layer
@export var flank_strafe_weight: float = 0.55
@export var ideal_dash_distance: float = 5.4
@export var too_close_distance: float = 2.6

var pruner: PrunerEnemy
var _flank_sign: float = 1.0


func setup(p_pruner: PrunerEnemy) -> void:
	pruner = p_pruner
	_flank_sign = 1.0 if (pruner.get_instance_id() % 2 == 0) else -1.0


func flip_flank_direction() -> void:
	_flank_sign = -_flank_sign


func should_pursue() -> bool:
	return pruner != null and pruner.sensor.is_aggroed and pruner.sensor.has_valid_target()


func should_start_dash_slash() -> bool:
	if not should_pursue() or not pruner.is_attack_ready():
		return false
	var dist := pruner.sensor.get_distance_to_target()
	if dist < pruner.dash_slash_data.min_trigger_range or dist > pruner.dash_slash_data.max_trigger_range:
		return false
	return has_line_of_sight_to_target()


func should_start_quick_snip() -> bool:
	if not should_pursue() or not pruner.is_quick_snip_ready():
		return false
	var dist := pruner.sensor.get_distance_to_target()
	return dist <= pruner.quick_snip_data.trigger_range


func should_backstep() -> bool:
	if not should_pursue() or not pruner.is_backstep_ready() or pruner.is_state_delay_active():
		return false
	var dist := pruner.sensor.get_distance_to_target()
	return dist < too_close_distance and not pruner.is_quick_snip_ready()


func has_line_of_sight_to_target() -> bool:
	if pruner == null or not pruner.sensor.has_valid_target():
		return false
	var space := pruner.get_world_3d().direct_space_state
	if space == null:
		return true
	var from := pruner.global_position + Vector3(0.0, 1.0, 0.0)
	var to := pruner.sensor.target.global_position + Vector3(0.0, 0.9, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, line_of_sight_mask, [pruner.get_rid()])
	var hit := space.intersect_ray(query)
	return hit.is_empty()


func compute_stalk_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := pruner.sensor.get_direction_to_target()
	var dist := pruner.sensor.get_distance_to_target()
	var right := Vector3(-to_target.z, 0.0, to_target.x) * _flank_sign
	var radial := Vector3.ZERO
	if dist > ideal_dash_distance + 1.0:
		radial = to_target
	elif dist < ideal_dash_distance - 1.2:
		radial = -to_target * 0.65
	else:
		radial = to_target * 0.35

	var sep := pruner.movement.compute_pack_separation()
	var combined := radial + right * flank_strafe_weight + sep
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func compute_backstep_direction() -> Vector3:
	if not should_pursue():
		return pruner.global_transform.basis.z.normalized()
	var away := -pruner.sensor.get_direction_to_target()
	var side := Vector3(-away.z, 0.0, away.x) * _flank_sign * 0.45
	var combined := away + side
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else away


func route_hit_reaction(hit_data: HitData) -> void:
	if pruner == null or pruner.health.is_dead:
		return
	var current := pruner.state_machine.current_state
	if current == null:
		return

	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= pruner.stats.poise_threshold
	if is_heavy and current.can_be_interrupted_by_heavy_hit():
		pruner.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data, "heavy": true})
	elif current.can_be_interrupted_by_light_hit():
		pruner.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data, "heavy": false})
