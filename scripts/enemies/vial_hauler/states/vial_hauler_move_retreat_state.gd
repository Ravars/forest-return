class_name VialHaulerMoveRetreatState
extends EnemyState
## Quick backward/lateral skitter keeping its vulnerable rear flask rack turned away from the player.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Retreat", 0.08)


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	if not hauler.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return
	if hauler.is_rack_broken:
		state_machine.transition_to(&"Panic_Run")
		return
	if not hauler.ai.should_retreat():
		if hauler.ai.should_start_salvo():
			state_machine.transition_to(&"Salvo_Windup")
		else:
			state_machine.transition_to(&"Move_Strut")
		return

	var retreat_dir := hauler.ai.compute_retreat_direction()
	hauler.movement.set_move_direction(retreat_dir, 1.1)
	# Keep headlights facing player so the rear wire rack stays protected
	hauler.movement.face_direction(hauler.sensor.get_direction_to_target(), delta, 1.3)
