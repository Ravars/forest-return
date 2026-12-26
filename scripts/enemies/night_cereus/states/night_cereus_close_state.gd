class_name NightCereusCloseState
extends EnemyState
## Folds up; the armour is back when it is done.

const DURATION := 0.4

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_remaining = DURATION
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play_scaled_to_duration(&"Close", DURATION, 0.05, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle_Closed")
