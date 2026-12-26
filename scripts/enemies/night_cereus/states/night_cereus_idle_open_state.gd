class_name NightCereusIdleOpenState
extends EnemyState
## Open between two fans. Shuts when the shade is gone or the player is.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	(enemy as NightCereusEnemy).set_closed(false)
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle_Open", 0.1)


func physics_update(delta: float) -> void:
	var cereus := enemy as NightCereusEnemy
	_elapsed += delta
	cereus.movement.face_direction(cereus.sensor.get_direction_to_target(), delta, 0.7)
	if not cereus.is_engaged() or not cereus.can_open():
		state_machine.transition_to(&"Close")
	elif _elapsed >= cereus.cereus_data.rest_duration and cereus.can_fire():
		state_machine.transition_to(&"Aim")
