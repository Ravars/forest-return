class_name JunkHermitShellOffState
extends EnemyState
## Jumps out of its skin.

const DURATION := 0.6

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_remaining = DURATION
	enemy.movement.halt_immediately()
	enemy.anim_controller.play_scaled_to_duration(&"Shell_Off", DURATION, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Naked_Run")
