class_name JunkHermitDigState
extends EnemyState
## No prop left: claws an old dumpster lid out of the floor litter.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_remaining = (enemy as JunkHermitEnemy).hermit_data.dig_duration
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Dig", 0.08)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Wear_Struggle")
