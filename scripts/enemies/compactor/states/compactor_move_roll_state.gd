class_name CompactorMoveRollState
extends EnemyState
## Code-driven pack pursuit. Fans around the player and transitions to Attack_Telegraph in leap range.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Roll", 0.08)


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	if not compactor.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	if compactor.ai.should_start_leap_bite():
		state_machine.transition_to(&"Attack_Telegraph")
		return

	var move_dir := compactor.ai.compute_pursuit_direction()
	compactor.movement.set_move_direction(move_dir)
	compactor.movement.face_direction(move_dir, delta)
