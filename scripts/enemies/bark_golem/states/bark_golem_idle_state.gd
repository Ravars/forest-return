class_name BarkGolemIdleState
extends EnemyState
## Heavy breathing stance holding wooden slab-shield forward guarding chest.


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	golem.movement.stop_horizontal()
	golem.set_frontal_block_active(true)
	golem.anim_controller.play(&"Idle", 0.12)


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	if golem.ai.should_pursue():
		state_machine.transition_to(&"Move_Stomp")
		return
	if golem.sensor.has_valid_target():
		golem.movement.face_direction(golem.sensor.get_direction_to_target(), delta)
