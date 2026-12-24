class_name BioVatSentinelAimTrackState
extends EnemyState
## Shuffles round to keep the player in front of it. Walks when it cannot see them.

const LOST_TIME := 0.7

var _lost: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_lost = 0.0
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Aim_TrackTurret", 0.15)


func physics_update(delta: float) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	sentinel.movement.stop_horizontal()
	if not sentinel.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	sentinel.turn_towards(sentinel.sensor.get_direction_to_target(), sentinel.sentinel_data.aim_turn_rate * delta)
	if sentinel.can_charge():
		if sentinel.movement.get_forward().angle_to(sentinel.sensor.get_direction_to_target()) < 0.5:
			state_machine.transition_to(&"Laser_Charge")
		return
	var too_far := sentinel.sensor.get_distance_to_target() > sentinel.sentinel_data.fire_distance
	_lost = _lost + delta if too_far or not sentinel.can_see_target() else 0.0
	if _lost >= LOST_TIME:
		state_machine.transition_to(&"Tripod_Walk")
