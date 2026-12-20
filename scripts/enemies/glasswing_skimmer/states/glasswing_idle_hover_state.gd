class_name GlasswingIdleHoverState
extends EnemyState


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle_Hover", 0.1)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	if sk.ai.should_pursue():
		state_machine.transition_to(&"Move_StrafeGlide")
		return
	if sk.sensor.has_valid_target():
		sk.movement.face_direction(sk.sensor.get_direction_to_target(), delta)
