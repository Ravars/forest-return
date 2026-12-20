class_name BroodHopperMoveSmallHopState
extends EnemyState


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_SmallHop", 0.1)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	if not hopper.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return
	if hopper.ai.should_tongue_snap():
		state_machine.transition_to(&"TongueSnap_Melee")
		return
	if hopper.ai.should_leap_spawn():
		state_machine.transition_to(&"Leap_CrouchWindup")
		return
	if hopper.ai.should_stationary_spawn():
		state_machine.transition_to(&"Brood_SpawnBurst")
		return

	var dir := hopper.ai.compute_hop_direction()
	hopper.movement.set_move_direction(dir)
	hopper.movement.face_direction(hopper.sensor.get_direction_to_target(), delta)
