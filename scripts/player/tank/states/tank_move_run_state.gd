class_name TankMoveRunState
extends PlayerState
## Heavy, purposeful run carrying the Rootbound Maul.


func enter(_context: Dictionary = {}) -> void:
	player.anim_controller.play(&"Move_Run", 0.08)


func physics_update(delta: float) -> void:
	if player.try_transition_to_action_from_neutral():
		return

	var move_dir := player.input_controller.get_move_direction()
	if move_dir.length_squared() <= 0.001:
		state_machine.transition_to(&"Idle_Combat")
		return

	player.movement.set_move_direction(move_dir)
	player.movement.face_direction(move_dir, delta)
