class_name JunkHermitPeekState
extends EnemyState
## Pops up to look, then creeps.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_remaining = (enemy as JunkHermitEnemy).hermit_data.peek_duration
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play_scaled_to_duration(&"Peek", _remaining, 0.05, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	enemy.movement.face_direction(enemy.sensor.get_direction_to_target(), delta)
	if _remaining <= 0.0:
		state_machine.transition_to(&"Walk" if (enemy as JunkHermitEnemy).ai.is_engaged() else &"Hidden")
