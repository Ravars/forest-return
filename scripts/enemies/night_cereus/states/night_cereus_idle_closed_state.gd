class_name NightCereusIdleClosedState
extends EnemyState
## Shut tight. Opens as soon as it stands in shade and sees the player, else goes looking for some.

func enter(_context: Dictionary = {}) -> void:
	(enemy as NightCereusEnemy).set_closed(true)
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle_Closed", 0.12)


func physics_update(delta: float) -> void:
	var cereus := enemy as NightCereusEnemy
	if not cereus.is_engaged():
		return
	cereus.movement.face_direction(cereus.sensor.get_direction_to_target(), delta)
	if cereus.can_open():
		if cereus.sensor.get_distance_to_target() <= cereus.cereus_data.fire_range:
			state_machine.transition_to(&"Open")
	else:
		state_machine.transition_to(&"Walk")
