class_name CrateDropperHoverMoveState
extends EnemyState
## Circles the player, loaded, until it is its turn to drop.

const WALL_CHECK := 0.6

var _next_check: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_next_check = WALL_CHECK
	(enemy as CrateDropperEnemy).set_flight_height((enemy as CrateDropperEnemy).drop_data.hover_height)
	enemy.anim_controller.play(&"Hover_Move", 0.15)


func physics_update(delta: float) -> void:
	var dropper := enemy as CrateDropperEnemy
	if not dropper.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return
	if dropper.ai.should_start_drop():
		state_machine.transition_to(&"Drop_Telegraph")
		return
	_next_check -= delta
	if _next_check <= 0.0:
		_next_check = WALL_CHECK
		dropper.ai.notice_wall()
	dropper.movement.set_move_direction(dropper.ai.compute_hover_direction())
	dropper.movement.face_direction(dropper.sensor.get_direction_to_target(), delta)
