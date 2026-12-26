class_name NightCereusOpenState
extends EnemyState
## Unfolds. From here on it can be hurt.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var cereus := enemy as NightCereusEnemy
	_remaining = cereus.cereus_data.open_duration
	cereus.set_closed(false)
	cereus.movement.stop_horizontal()
	cereus.anim_controller.play_scaled_to_duration(&"Open", _remaining, 0.05, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	enemy.movement.face_direction(enemy.sensor.get_direction_to_target(), delta)
	if _remaining <= 0.0:
		state_machine.transition_to(&"Aim" if (enemy as NightCereusEnemy).can_fire() else &"Idle_Open")
