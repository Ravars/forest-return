class_name StalkerCaneComboState
extends TankComboAttackState
## The Split Cane's chain: cuts that never stop the feet. It goes round for as long as the attack is pressed.

const WALK := 0.62


func enter(context: Dictionary = {}) -> void:
	super(context)
	var way := player.input_controller.get_move_direction()
	# The step of a cut carries towards the robot, never against where the player is going.
	if not is_dash_attack() and way.length_squared() > 0.001 and way.dot(_attack_dir) < 0.35:
		player.movement.halt_immediately()


func physics_update(delta: float) -> void:
	if not is_dash_attack():
		var way := player.input_controller.get_move_direction()
		if way.length_squared() > 0.001:
			player.movement.set_move_direction(way, WALK)
		else:
			player.movement.stop_horizontal()
	super(delta)
