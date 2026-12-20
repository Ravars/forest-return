class_name CentipedeIdleCoilBreathState
extends EnemyState


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle_CoilBreath", 0.14)


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	if not boss.sensor.has_valid_target():
		return
	var next_atk := boss.ai.choose_next_attack()
	if not next_atk.is_empty():
		state_machine.transition_to(next_atk)
		return
	if boss.sensor.is_aggroed:
		state_machine.transition_to(&"Move_SlitherWave")
		return
	boss.movement.face_direction(boss.sensor.get_direction_to_target(), delta)
