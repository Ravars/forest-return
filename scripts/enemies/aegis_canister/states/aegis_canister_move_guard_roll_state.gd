extends EnemyState
## Rolls to the guard spot at a steady crawl. The treads run backwards when it reverses.

const TREAD_SPEED := 1.9
const STUCK_TIME := 0.5

var aegis: AegisCanisterEnemy
var _stuck: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	_stuck = 0.0
	aegis.anim_controller.play(&"Move_GuardRoll", 0.15)


func exit() -> void:
	aegis.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	if not aegis.ai.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	aegis.ai.update_ward(delta)
	aegis.turn_towards(aegis.sensor.get_direction_to_target(), delta)
	if aegis.ai.should_pulse():
		state_machine.transition_to(&"Shield_Pulse")
		return
	var offset := aegis.ai.get_guard_position() - aegis.global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance <= aegis.guard_data.arrive_distance:
		state_machine.transition_to(&"Idle")
		return
	aegis.movement.set_move_direction(offset.normalized() + aegis.movement.compute_cover_avoidance(), clampf(distance, 0.35, 1.0))
	var ground := Vector3(aegis.velocity.x, 0.0, aegis.velocity.z)
	var direction := -1.0 if ground.dot(aegis.movement.get_forward()) < -0.3 else 1.0
	aegis.anim_controller.play(&"Move_GuardRoll", 0.15, direction * clampf(ground.length() / TREAD_SPEED, 0.35, 1.6))
	_stuck = _stuck + delta if ground.length() < 0.2 else 0.0
	if _stuck >= STUCK_TIME:
		state_machine.transition_to(&"Idle")
