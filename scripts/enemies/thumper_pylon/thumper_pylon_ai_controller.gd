class_name ThumperPylonAIController
extends Node
## Decides when The Thumper-Pylon walks, when it pounds, and what a hit does to it.

var pylon: ThumperPylonEnemy

const PACING_KEY := &"thumper_hoist"


func setup(p_pylon: ThumperPylonEnemy) -> void:
	pylon = p_pylon


func should_pursue() -> bool:
	return pylon.sensor.is_aggroed and pylon.sensor.has_valid_target()


func is_in_reach(planted: bool) -> bool:
	var reach := pylon.beat_data.stay_range if planted else pylon.beat_data.plant_range
	return should_pursue() and pylon.sensor.get_distance_to_target() <= reach


func is_our_turn() -> bool:
	if PackPacing.last_actor_id(PACING_KEY) == pylon.get_instance_id():
		return true
	return PackPacing.is_ready(PACING_KEY, pylon.beat_data.beat_stagger)


func note_hoist() -> void:
	PackPacing.mark(PACING_KEY, pylon)


func compute_walk_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var move := pylon.sensor.get_direction_to_target() + pylon.movement.compute_pack_separation()
	move.y = 0.0
	return move.normalized() if move.length_squared() > 0.0001 else Vector3.ZERO


func route_hit_reaction(hit_data: HitData) -> void:
	if pylon.health.is_dead:
		return
	if pylon.is_pounding():
		if pylon.breaks_beat(hit_data):
			var by: Node = hit_data.source if is_instance_valid(hit_data.source) else null
			pylon.state_machine.transition_to(&"Jammed", {"by": by}, true)
		return
	# Retracting and jammed it is open, but never thrown off its beat.
	if pylon.state_machine.get_current_state_name() in [&"Idle", &"Move_Stomp"] and hit_data.is_heavy():
		pylon.state_machine.transition_to(&"Hit_React", {}, true)
