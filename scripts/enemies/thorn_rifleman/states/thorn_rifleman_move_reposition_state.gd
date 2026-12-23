extends EnemyState
## Tripod scuttle to a far sightline. A plain walk: it can be caught and never dashes.

const ARRIVE_DISTANCE := 0.45
const STUCK_TIME := 0.35

var rifleman: ThornRiflemanEnemy
var _point: Vector3 = Vector3.ZERO
var _timer: float = 0.0
var _stuck: float = 0.0


func enter(context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_point = context.get("point", rifleman.global_position)
	_timer = rifleman.rail_data.max_reposition_time
	_stuck = 0.0
	rifleman.anim_controller.play(&"Move_Reposition", 0.14)


func exit() -> void:
	rifleman.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	_timer -= delta
	var to_point := _point - rifleman.global_position
	to_point.y = 0.0
	if _timer <= 0.0 or to_point.length() <= ARRIVE_DISTANCE or not rifleman.ai.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	var direction := to_point.normalized()
	rifleman.movement.set_move_direction(direction + rifleman.movement.compute_pack_separation() * 0.25)
	rifleman.movement.face_direction(direction, delta)
	var speed := Vector2(rifleman.velocity.x, rifleman.velocity.z).length()
	_stuck = _stuck + delta if speed < rifleman.stats.move_speed * 0.25 else 0.0
	if _stuck >= STUCK_TIME:
		state_machine.transition_to(&"Idle")
