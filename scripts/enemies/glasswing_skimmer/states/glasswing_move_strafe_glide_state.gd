class_name GlasswingMoveStrafeGlideState
extends EnemyState


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_StrafeGlide", 0.08)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	if not sk.ai.should_pursue():
		state_machine.transition_to(&"Idle_Hover")
		return
	if sk.ai.should_dive_sting():
		state_machine.transition_to(&"DiveSting_Melee")
		return
	if sk.ai.should_aim_volley():
		state_machine.transition_to(&"Aim_LockWindup")
		return

	var dir := sk.ai.compute_strafe_direction()
	sk.movement.set_move_direction(dir)
	sk.movement.face_direction(sk.sensor.get_direction_to_target(), delta)
