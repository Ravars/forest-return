class_name BarkGolemMoveStompState
extends EnemyState
## Hulking bipedal march keeping wooden slab-shield angled forward as mobile cover.


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	golem.set_frontal_block_active(true)
	golem.anim_controller.play(&"Move_Stomp", 0.12)


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	if not golem.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	if golem.ai.should_start_shield_bash():
		state_machine.transition_to(&"ShieldBash_Swipe")
		return

	if golem.ai.should_start_slam():
		state_machine.transition_to(&"Slam_Windup")
		return

	var move_dir := golem.ai.compute_stomp_direction()
	golem.movement.set_move_direction(move_dir)
	var face_dir := golem.sensor.get_direction_to_target()
	golem.movement.face_direction(face_dir if face_dir.length_squared() > 0.001 else move_dir, delta)
