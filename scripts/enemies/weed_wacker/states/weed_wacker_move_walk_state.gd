class_name WeedWackerMoveWalkState
extends EnemyState
## Heavy stalking walk. Moves slower than the player so they can bait a wall-crash position.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Walk", 0.1)


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	if not ww.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	if ww.ai.should_start_spin():
		state_machine.transition_to(&"Spin_Windup")
		return
	if ww.ai.should_start_charge():
		state_machine.transition_to(&"Charge_Windup")
		return

	var move_dir := ww.ai.compute_stalking_direction()
	ww.movement.set_move_direction(move_dir)
	ww.movement.face_direction(move_dir, delta)
