class_name HarvesterMoveTreadRollState
extends EnemyState
## Heavy deliberate tank tread advance. Selects directional Phase 1/2 attacks as range opens.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_TreadRoll", 0.1)


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	if boss.pending_phase2_transition and boss.current_phase < 2:
		state_machine.transition_to(&"P2_Transition_OpenFurnace")
		return

	if not boss.sensor.has_valid_target():
		state_machine.transition_to(&"Idle")
		return

	var next_attack := boss.ai.choose_next_attack()
	if not next_attack.is_empty():
		state_machine.transition_to(next_attack)
		return

	var dir := boss.sensor.get_direction_to_target()
	boss.movement.set_move_direction(dir)
	boss.movement.face_direction(dir, delta)
