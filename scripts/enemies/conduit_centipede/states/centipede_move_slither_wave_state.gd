class_name CentipedeMoveSlitherWaveState
extends EnemyState


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_SlitherWave", 0.12)


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	if not boss.sensor.has_valid_target():
		state_machine.transition_to(&"Idle_CoilBreath")
		return
	var next_atk := boss.ai.choose_next_attack()
	if not next_atk.is_empty():
		state_machine.transition_to(next_atk)
		return
	var to_target := boss.sensor.get_direction_to_target()
	var wave := sin(Time.get_ticks_msec() * 0.0052) * 0.72
	var side := Vector3(-to_target.z, 0.0, to_target.x) * wave
	var dir := (to_target + side).normalized()
	boss.movement.set_move_direction(dir, 1.1)
	boss.movement.face_direction(dir, delta, 1.35)
