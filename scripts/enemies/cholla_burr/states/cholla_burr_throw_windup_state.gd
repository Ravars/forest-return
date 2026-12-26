class_name ChollaBurrThrowWindupState
extends EnemyState
## Pulls the catapult back, turning with the player.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var cholla := enemy as ChollaBurrEnemy
	_remaining = cholla.burr_data.windup_duration
	cholla.movement.stop_horizontal()
	cholla.anim_controller.play_scaled_to_duration(&"Throw_Windup", _remaining, 0.05, true)
	cholla.note_throw_started()


func physics_update(delta: float) -> void:
	_remaining -= delta
	enemy.movement.face_direction(enemy.sensor.get_direction_to_target(), delta, 1.4)
	if _remaining <= 0.0:
		state_machine.transition_to(&"Throw")
