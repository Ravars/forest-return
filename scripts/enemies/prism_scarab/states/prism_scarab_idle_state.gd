class_name PrismScarabIdleState
extends EnemyState
## Sits shut until it notices the player.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.2)


func physics_update(_delta: float) -> void:
	if (enemy as PrismScarabEnemy).is_engaged():
		state_machine.transition_to(&"Move_March")
