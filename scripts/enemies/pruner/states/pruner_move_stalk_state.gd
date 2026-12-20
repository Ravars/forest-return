class_name PrunerMoveStalkState
extends EnemyState
## Predatory flanking stalk to line up diagonal Dash-Slash lanes or punish close crowding.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Stalk", 0.1)


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	if not pruner.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	if pruner.ai.should_start_quick_snip():
		state_machine.transition_to(&"QuickSnip_Melee")
		return

	if pruner.ai.should_start_dash_slash():
		state_machine.transition_to(&"DashSlash_DoubleSnap")
		return

	if pruner.ai.should_backstep():
		state_machine.transition_to(&"Move_Backstep")
		return

	var move_dir := pruner.ai.compute_stalk_direction()
	pruner.movement.set_move_direction(move_dir)
	var face_dir := pruner.sensor.get_direction_to_target()
	pruner.movement.face_direction(face_dir if face_dir.length_squared() > 0.001 else move_dir, delta)
