class_name PrismScarabPrismCloseState
extends EnemyState
## Snaps shut.

const DURATION := 0.4

var _left: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_left = DURATION
	enemy.movement.halt_immediately()
	enemy.anim_controller.play_scaled_to_duration(&"PrismClose_Snap", DURATION, 0.05, true)


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		state_machine.transition_to(&"Move_March")
