class_name ChollaBurrScuttleState
extends EnemyState
## Keeps a stone's throw away, circling, until it can throw.

var _side: float = 1.0


func enter(_context: Dictionary = {}) -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	enemy.anim_controller.play(&"Scuttle", 0.1)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var cholla := enemy as ChollaBurrEnemy
	if not cholla.sensor.is_aggroed or not cholla.sensor.has_valid_target():
		state_machine.transition_to(&"Idle")
		return
	if cholla.burrs <= 0:
		state_machine.transition_to(&"Regrow")
		return
	if cholla.should_throw():
		state_machine.transition_to(&"Throw_Windup")
		return
	var toward := cholla.sensor.get_direction_to_target()
	var distance := cholla.sensor.get_distance_to_target()
	var direction := toward.cross(Vector3.UP) * _side
	if distance > cholla.burr_data.far_distance:
		direction = toward
	elif distance < cholla.burr_data.near_distance:
		direction = direction * 0.5 - toward
	if cholla.movement.has_hit_wall_along(direction):
		_side = -_side
	cholla.movement.set_move_direction(direction + cholla.movement.compute_pack_separation())
	cholla.movement.face_direction(toward, delta)
