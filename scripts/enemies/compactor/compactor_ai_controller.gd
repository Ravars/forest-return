class_name CompactorAIController
extends Node
## Dedicated AI decision and reaction routing controller for The Compactor.
## Kept separate from EnemyMovement and EnemyBase to avoid monolithic scripts.

@export_range(0.0, 45.0, 1.0) var max_pack_flank_angle_deg: float = 28.0
@export_range(0.5, 6.0, 0.1) var flank_blend_distance: float = 4.5

var compactor: CompactorEnemy
var _flank_angle_rad: float = 0.0

## Physics frame on which any Compactor last began an attack; keeps the pack from biting in unison.
static var _last_pack_attack_frame: int = -100000

const ATTACK_STATES: Array[StringName] = [&"Attack_Telegraph", &"Attack_LeapBite", &"Scrap_Spit"]


func setup(p_compactor: CompactorEnemy) -> void:
	compactor = p_compactor
	# Deterministic spread per instance so packs fan around the player instead of stacking.
	var hash_slot := absi(int(compactor.get_instance_id())) % 5
	var normalized_slot := (float(hash_slot) - 2.0) / 2.0 # -1.0 .. +1.0
	_flank_angle_rad = deg_to_rad(normalized_slot * max_pack_flank_angle_deg)


func should_pursue() -> bool:
	return compactor != null and compactor.sensor.is_aggroed and compactor.sensor.has_valid_target()


func should_start_leap_bite() -> bool:
	if not should_pursue() or not compactor.is_attack_ready():
		return false
	var dist := compactor.sensor.get_distance_to_target()
	return dist <= compactor.leap_bite_attack.trigger_range and _has_attack_turn()


func should_start_spit() -> bool:
	if not compactor.is_crammed or not should_pursue() or not compactor.is_attack_ready():
		return false
	return compactor.sensor.get_distance_to_target() <= compactor.pack_data.spit_range and _has_attack_turn()


## A pack takes turns: few attackers at once, never two starting on the same beat.
func _has_attack_turn() -> bool:
	var gap := float(Engine.get_physics_frames() - _last_pack_attack_frame) / float(Engine.physics_ticks_per_second)
	if gap < compactor.pack_data.attack_stagger:
		return false
	var attackers := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as CompactorEnemy
		if other != null and other != compactor and other.state_machine.get_current_state_name() in ATTACK_STATES:
			attackers += 1
	return attackers < compactor.pack_data.max_attackers


func note_attack_started() -> void:
	_last_pack_attack_frame = Engine.get_physics_frames()


## Nearest free scrap pile worth a detour, or null. One already claimed by this Compactor stays valid.
func find_scrap() -> CompactorScrapPile:
	if compactor.is_crammed or not should_pursue():
		return null
	var best: CompactorScrapPile = null
	var best_distance := compactor.pack_data.scrap_seek_range
	for node in get_tree().get_nodes_in_group(CompactorScrapPile.GROUP):
		var pile := node as CompactorScrapPile
		if pile == null or pile.is_queued_for_deletion() or (pile.is_claimed() and pile.eater != compactor):
			continue
		var distance := pile.global_position.distance_to(compactor.global_position)
		if distance < best_distance:
			best_distance = distance
			best = pile
	return best


func compute_pursuit_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO

	var to_target := compactor.sensor.get_direction_to_target()
	var dist := compactor.sensor.get_distance_to_target()
	var separation := compactor.movement.compute_pack_separation()

	if compactor.is_crammed:
		return _circle(to_target, dist, separation, compactor.pack_data.spit_keep_distance)
	# In range but waiting for a turn: prowl around the player.
	if compactor.is_attack_ready() and dist < compactor.pack_data.circle_radius and not _has_attack_turn():
		return _circle(to_target, dist, separation, compactor.pack_data.circle_radius)

	# While attack is on cooldown, disengage/backpedal to reset leap spacing instead of hugging the player.
	var disengage_dist := maxf(compactor.leap_bite_attack.trigger_range * 1.45, 4.2)
	if not compactor.is_attack_ready() and dist < disengage_dist:
		var strafe_sign := 1.0 if _flank_angle_rad >= 0.0 else -1.0
		var strafe := Vector3(-to_target.z, 0.0, to_target.x) * strafe_sign
		var retreat := (-to_target * 0.85) + (strafe * 0.55) + separation
		retreat.y = 0.0
		return retreat.normalized() if retreat.length_squared() > 0.0001 else -to_target

	# Fan out while closing distance; straighten directly toward target near leap range.
	var flank_weight := clampf((dist - compactor.leap_bite_attack.trigger_range) / maxf(flank_blend_distance, 0.1), 0.0, 1.0)
	var steered := to_target.rotated(Vector3.UP, _flank_angle_rad * flank_weight)
	var combined := steered + separation
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func _circle(to_target: Vector3, dist: float, separation: Vector3, radius: float) -> Vector3:
	var side := 1.0 if _flank_angle_rad >= 0.0 else -1.0
	var tangent := Vector3(-to_target.z, 0.0, to_target.x) * side
	var move := tangent + to_target * clampf((dist - radius) * 0.9, -1.4, 1.4) + separation
	move.y = 0.0
	return move.normalized() if move.length_squared() > 0.0001 else tangent


func route_hit_reaction(hit_data: HitData) -> void:
	if compactor == null or compactor.health.is_dead:
		return
	var current := compactor.state_machine.current_state
	if current == null:
		return

	# Strong / Heavy hits trigger Stagger_Knockback (including cancelling Attack_Telegraph).
	var triggers_heavy := hit_data.is_heavy() or hit_data.poise_damage >= compactor.stats.poise_threshold
	if triggers_heavy and current.can_be_interrupted_by_heavy_hit():
		compactor.state_machine.transition_to(&"Stagger_Knockback", {"hit_data": hit_data}, true)
		return

	# Light / Mid hits trigger Hit_React during interruptible states.
	if current.can_be_interrupted_by_light_hit():
		compactor.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data}, true)
