class_name BioVatSentinelIdleState
extends EnemyState
## The fish go round. Waits until it notices the player.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.2)


func physics_update(_delta: float) -> void:
	if (enemy as BioVatSentinelEnemy).is_engaged():
		state_machine.transition_to(&"Aim_Track")
