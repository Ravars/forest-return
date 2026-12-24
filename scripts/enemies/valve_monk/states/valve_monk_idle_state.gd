class_name ValveMonkIdleState
extends EnemyState
## Hands folded, waiting.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.15)


func physics_update(_delta: float) -> void:
	if (enemy as ValveMonkEnemy).ai.is_engaged():
		state_machine.transition_to(&"Walk")
