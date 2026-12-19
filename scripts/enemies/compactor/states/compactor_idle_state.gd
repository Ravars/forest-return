class_name CompactorIdleState
extends EnemyState
## Patrol / ready state. Transitions to Move_Roll on player detection or pack aggro.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.1)


func physics_update(_delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	if compactor.ai.should_pursue():
		state_machine.transition_to(&"Move_Roll")
