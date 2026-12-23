class_name MulchSpitterMoveGroundedHobbleState
extends EnemyState
## Degraded post-glass-break movement (HP <= 50%).
## It stops zoning, limps at the player leaking sludge and throws panic splashes up close.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_GroundedHobble", 0.1)


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	if not spitter.ai.should_pursue():
		state_machine.transition_to(&"Idle_Hover")
		return

	spitter.leak_trail()
	if spitter.ai.should_start_panic_splash():
		state_machine.transition_to(&"Panic_Splash")
		return

	var move_dir := spitter.ai.compute_reposition_direction()
	spitter.movement.set_move_direction(move_dir, spitter.lob_attack.grounded_speed_multiplier)
	spitter.movement.face_direction(spitter.sensor.get_direction_to_target(), delta, 0.7)
