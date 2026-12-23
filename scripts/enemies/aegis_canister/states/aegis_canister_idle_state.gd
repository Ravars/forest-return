extends EnemyState
## Holding position with the wall up, slowly turning to keep facing the player.

var aegis: AegisCanisterEnemy


func enter(_context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	aegis.movement.stop_horizontal()
	aegis.anim_controller.play(&"Idle", 0.18)


func physics_update(delta: float) -> void:
	if not aegis.ai.is_engaged():
		return
	aegis.ai.update_ward(delta)
	aegis.turn_towards(aegis.sensor.get_direction_to_target(), delta)
	if aegis.ai.should_pulse():
		state_machine.transition_to(&"Shield_Pulse")
		return
	var offset := aegis.ai.get_guard_position() - aegis.global_position
	offset.y = 0.0
	if offset.length() > aegis.guard_data.arrive_distance * 2.0:
		state_machine.transition_to(&"Move_GuardRoll")
