class_name PrunerIdleState
extends EnemyState
## Mantis-like ready stance; transitions into predatory stalking once aggroed.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.1)


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	if pruner.ai.should_pursue():
		state_machine.transition_to(&"Move_Stalk")
		return
	if pruner.sensor.has_valid_target():
		pruner.movement.face_direction(pruner.sensor.get_direction_to_target(), delta)
