class_name MirrorLilyIdleState
extends EnemyState
## Bobs in place until it notices the player.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.2)


func physics_update(_delta: float) -> void:
	if (enemy as MirrorLilyEnemy).ai.is_engaged():
		state_machine.transition_to(&"Drift_Move")
