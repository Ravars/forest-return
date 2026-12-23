class_name CentipedeIdleCoilBreathState
extends CentipedeState


func _begin(_context: Dictionary) -> void:
	boss.anim_controller.play(&"Idle_CoilBreath", 0.14)


func _tick(delta: float) -> void:
	if not boss.sensor.has_valid_target():
		return
	var next_attack := boss.ai.choose_next_attack()
	if not next_attack.is_empty():
		state_machine.transition_to(next_attack)
	elif boss.sensor.is_aggroed and elapsed > 0.12:
		state_machine.transition_to(&"Move_SlitherWave")
	else:
		boss.movement.face_direction(boss.sensor.get_direction_to_target(), delta)
