class_name MirrorLilyDriftMoveState
extends EnemyState
## Floats at walking pace to a corner it can work from. Slow enough to be caught.

const ARRIVE_DISTANCE := 0.5

var _point: Vector3 = Vector3.INF
var _left: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	_left = lily.lily_data.max_drift_time
	# Working alone, it looks for a corner with the sniper again every time.
	_point = lily.global_position if not lily.ai.is_alone and lily.ai.is_spot_good() else lily.ai.find_spot()
	lily.anim_controller.play(&"Drift_Move", 0.18)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var lily := enemy as MirrorLilyEnemy
	_left -= delta
	if not lily.ai.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	# With no useful corner in reach it simply comes closer.
	var goal := _point if _point != Vector3.INF else lily.sensor.target.global_position
	var to_goal := goal - lily.global_position
	to_goal.y = 0.0
	if _left <= 0.0 or to_goal.length() <= ARRIVE_DISTANCE:
		state_machine.transition_to(&"Mirror_Hold")
		return
	var heading := to_goal.normalized() + lily.movement.compute_pack_separation() * 0.4
	if to_goal.length() > 1.5:
		heading += lily.movement.compute_cover_avoidance()
	lily.movement.set_move_direction(heading)
	lily.movement.face_direction(heading, delta)
