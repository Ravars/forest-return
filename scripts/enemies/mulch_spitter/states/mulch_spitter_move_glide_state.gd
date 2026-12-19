class_name MulchSpitterMoveGlideState
extends EnemyState
## Aerial kiting reposition (HP > 50%). Transitions to Move_Retreat or Attack_Windup.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Glide", 0.1)


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	if spitter.is_dome_broken:
		state_machine.transition_to(&"Move_GroundedHobble")
		return
	if not spitter.ai.should_pursue():
		state_machine.transition_to(&"Idle_Hover")
		return
	if spitter.ai.should_retreat():
		state_machine.transition_to(&"Move_Retreat")
		return
	if spitter.ai.should_start_lob():
		state_machine.transition_to(&"Attack_Windup")
		return

	var move_dir := spitter.ai.compute_reposition_direction()
	spitter.movement.set_move_direction(move_dir)
	spitter.movement.face_direction(spitter.sensor.get_direction_to_target(), delta)
