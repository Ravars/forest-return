class_name ValveMonkWalkState
extends EnemyState
## Paces at a distance until it may open the vents.

const WALL_CHECK := 0.6

var _next_check: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_next_check = WALL_CHECK
	enemy.anim_controller.play(&"Walk", 0.15)


func physics_update(delta: float) -> void:
	var monk := enemy as ValveMonkEnemy
	if not monk.ai.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	if monk.ai.should_cast():
		state_machine.transition_to(&"Valve_Grab")
		return
	_next_check -= delta
	if _next_check <= 0.0:
		_next_check = WALL_CHECK
		monk.ai.notice_wall()
	monk.movement.set_move_direction(monk.ai.compute_move_direction())
	monk.movement.face_direction(monk.sensor.get_direction_to_target(), delta)
