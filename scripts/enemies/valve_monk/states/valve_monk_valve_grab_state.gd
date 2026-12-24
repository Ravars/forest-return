class_name ValveMonkValveGrabState
extends EnemyState
## Takes hold of its wheel. A hit still breaks this off.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var monk := enemy as ValveMonkEnemy
	_elapsed = 0.0
	monk.ai.note_cast_started()
	monk.movement.stop_horizontal()
	monk.anim_controller.play_scaled_to_duration(&"Valve_Grab", monk.monk_data.grab_duration, 0.06, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	enemy.movement.face_direction(enemy.sensor.get_direction_to_target(), delta)
	if _elapsed >= (enemy as ValveMonkEnemy).monk_data.grab_duration:
		state_machine.transition_to(&"Valve_Crank")
