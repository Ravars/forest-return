class_name CrateDropperIdleState
extends EnemyState
## Hangs in the air until it sees the player.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.15)


func physics_update(_delta: float) -> void:
	var dropper := enemy as CrateDropperEnemy
	if not dropper.is_loaded:
		state_machine.transition_to(&"Reload")
	elif dropper.ai.should_pursue():
		state_machine.transition_to(&"Hover_Move")
