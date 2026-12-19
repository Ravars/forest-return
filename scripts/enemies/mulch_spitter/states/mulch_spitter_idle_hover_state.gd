class_name MulchSpitterIdleHoverState
extends EnemyState
## Aerial ready state. Transitions to Move_Retreat, Attack_Windup, or Move_Glide/Hobble.


func enter(_context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	spitter.movement.stop_horizontal()
	if spitter.is_dome_broken:
		spitter.anim_controller.play(&"Move_GroundedHobble", 0.1, 0.25)
	else:
		spitter.anim_controller.play(&"Idle_Hover", 0.1)


func physics_update(_delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	if not spitter.ai.should_pursue():
		return

	if spitter.ai.should_retreat():
		state_machine.transition_to(&"Move_Retreat")
		return
	if spitter.ai.should_start_lob():
		state_machine.transition_to(&"Attack_Windup")
		return
	state_machine.transition_to(spitter.ai.get_locomotion_state_name())
