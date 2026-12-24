class_name BioVatSentinelTripodWalkState
extends EnemyState
## Stalks towards the player until it has a clear line again.

const MIN_TIME := 0.6

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	enemy.anim_controller.play(&"Tripod_Walk", 0.15)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	_elapsed += delta
	if not sentinel.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	var close := sentinel.sensor.get_distance_to_target() <= sentinel.sentinel_data.fire_distance - 1.0
	if _elapsed >= MIN_TIME and close and sentinel.can_see_target():
		state_machine.transition_to(&"Aim_Track")
		return
	var heading := sentinel.sensor.get_direction_to_target()
	sentinel.movement.set_move_direction(heading)
	sentinel.movement.set_move_direction(heading + sentinel.movement.compute_pack_separation())
	sentinel.movement.face_direction(heading, delta)
