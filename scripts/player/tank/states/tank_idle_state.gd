class_name TankIdleState
extends PlayerState
## Grounded combat idle stance. Transitions immediately into Run, Dash, Combo, Heavy, or Special.


func enter(_context: Dictionary = {}) -> void:
	player.movement.stop_horizontal()
	player.anim_controller.play(&"Idle_Combat", 0.1)


func physics_update(_delta: float) -> void:
	if player.try_transition_to_action_from_neutral():
		return

	var move_dir := player.input_controller.get_move_direction()
	if move_dir.length_squared() > 0.001:
		state_machine.transition_to(&"Move_Run")
