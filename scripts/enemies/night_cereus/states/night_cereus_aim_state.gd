class_name NightCereusAimState
extends EnemyState
## Leans back over five drawn lanes, which no longer turn.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var cereus := enemy as NightCereusEnemy
	_remaining = cereus.cereus_data.aim_duration
	cereus.set_closed(false)
	cereus.movement.halt_immediately()
	if cereus.sensor.has_valid_target():
		cereus.movement.face_direction(cereus.sensor.get_direction_to_target(), 1.0, 20.0)
	cereus.vfx.show_fan()
	cereus.anim_controller.play_scaled_to_duration(&"Aim", _remaining, 0.05, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Fire")
