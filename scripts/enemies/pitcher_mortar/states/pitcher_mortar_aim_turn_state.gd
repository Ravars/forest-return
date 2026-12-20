class_name PitcherMortarAimTurnState
extends EnemyState
## Rotates smoothly on brass trunnions to aim at the player while tripod legs stay anchored.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.halt_immediately()
	enemy.anim_controller.play(&"Aim_Turn", 0.1)


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	if not mortar.ai.has_active_target():
		state_machine.transition_to(&"Idle")
		return

	mortar.movement.face_direction(mortar.sensor.get_direction_to_target(), delta, 1.1)
	if mortar.ai.is_aligned_with_target():
		if mortar.ai.should_start_artillery():
			if mortar.should_use_triple_barrage():
				state_machine.transition_to(&"TripleLob_Barrage")
			else:
				state_machine.transition_to(&"Mortar_ChargeWindup")
		else:
			state_machine.transition_to(&"Idle")
