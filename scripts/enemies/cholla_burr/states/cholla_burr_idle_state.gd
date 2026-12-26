class_name ChollaBurrIdleState
extends EnemyState
## Looks about until a player comes near.

func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.12)


func physics_update(_delta: float) -> void:
	if enemy.sensor.is_aggroed and enemy.sensor.has_valid_target():
		state_machine.transition_to(&"Scuttle")
