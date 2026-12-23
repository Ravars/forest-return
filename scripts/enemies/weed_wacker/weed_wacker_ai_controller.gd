class_name WeedWackerAIController
extends Node
## Dedicated AI decision and hit-reaction controller for The Weed-Wacker.
## Handles line-of-sight checks for charging and suppresses flinches during unstoppable charge.

@export var line_of_sight_mask: int = 1 # World layer

var weed_wacker: WeedWackerEnemy

## Physics frame on which any Weed-Wacker last began a charge; two never start together.
static var _last_charge_frame: int = -100000


func setup(p_weed_wacker: WeedWackerEnemy) -> void:
	weed_wacker = p_weed_wacker


func should_pursue() -> bool:
	return weed_wacker != null and weed_wacker.sensor.is_aggroed and weed_wacker.sensor.has_valid_target()


func should_start_charge() -> bool:
	if not should_pursue() or not weed_wacker.is_attack_ready():
		return false
	var dist := weed_wacker.sensor.get_distance_to_target()
	if dist > weed_wacker.charge_attack.trigger_range or not _has_charge_turn():
		return false
	return has_line_of_sight_to_target()


## Close range answer: one spin, then it always goes back to charging.
func should_start_spin() -> bool:
	if not should_pursue() or not weed_wacker.is_attack_ready() or weed_wacker.just_spun:
		return false
	return weed_wacker.sensor.get_distance_to_target() <= weed_wacker.charge_attack.spin_trigger_range


func note_charge_started() -> void:
	_last_charge_frame = Engine.get_physics_frames()


func _has_charge_turn() -> bool:
	var gap := float(Engine.get_physics_frames() - _last_charge_frame) / float(Engine.physics_ticks_per_second)
	return gap >= weed_wacker.charge_attack.charge_stagger


func has_line_of_sight_to_target() -> bool:
	if weed_wacker == null or not weed_wacker.sensor.has_valid_target():
		return false
	var space := weed_wacker.get_world_3d().direct_space_state
	if space == null:
		return true
	var from := weed_wacker.global_position + Vector3(0.0, 0.85, 0.0)
	var to := weed_wacker.sensor.target.global_position + Vector3(0.0, 0.85, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, line_of_sight_mask, [weed_wacker.get_rid()])
	var hit := space.intersect_ray(query)
	return hit.is_empty()


func compute_stalking_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := weed_wacker.sensor.get_direction_to_target()
	var sep := weed_wacker.movement.compute_pack_separation()
	var combined := to_target + sep
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func route_hit_reaction(_hit_data: HitData) -> void:
	if weed_wacker == null or weed_wacker.health.is_dead:
		return
	var current := weed_wacker.state_machine.current_state
	if current == null:
		return

	# Additive flinch only during Idle / Move_Walk / Charge_Brake.
	# Completely suppressed during Charge_Windup, Charge_Run (hyper-armor), and WallCrash states.
	if current.can_be_interrupted_by_light_hit():
		weed_wacker.trigger_additive_flinch()
