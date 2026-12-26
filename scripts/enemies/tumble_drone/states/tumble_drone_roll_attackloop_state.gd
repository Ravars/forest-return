class_name TumbleDroneRollAttackLoopState
extends EnemyState
## Rolls until the lane ends or something stops it. ShadeCover knows this state by name.

var _travelled: float = 0.0
var _last: Vector3


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var drone := enemy as TumbleDroneEnemy
	if not context.get("sent", false):
		drone.is_hit_back = false
	_travelled = 0.0
	_last = drone.global_position
	drone.start_rolling()
	drone.set_player_body_passthrough(true)
	drone.set_ally_body_passthrough(true)
	drone.anim_controller.play(&"Roll_AttackLoop", 0.04, 1.7 if drone.is_hit_back else 1.0, true)


func exit() -> void:
	var drone := enemy as TumbleDroneEnemy
	drone.set_ally_body_passthrough(false)
	drone.set_player_body_passthrough(false)
	drone.movement.stop_horizontal()
	drone.start_attack_cooldown(drone.drone_data.roll_cooldown)


func physics_update(delta: float) -> void:
	var drone := enemy as TumbleDroneEnemy
	var data := drone.drone_data
	drone.strike_around()
	if drone.movement.get_wall_collision_normal(drone.roll_direction, 0.5).length_squared() > 0.0 and not _will_flatten(drone):
		drone.emit_vfx_event(&"crash", {})
		state_machine.transition_to(&"Dizzy")
		return
	_travelled += Vector2(drone.global_position.x - _last.x, drone.global_position.z - _last.z).length()
	_last = drone.global_position
	if _travelled >= (data.hit_back_distance if drone.is_hit_back else data.roll_distance):
		state_machine.transition_to(&"Dizzy" if drone.is_hit_back else &"Roll_Stop")
		return
	var speed := data.hit_back_speed if drone.is_hit_back else data.roll_speed
	drone.movement.set_move_direction(drone.roll_direction, speed / maxf(drone.stats.move_speed, 0.1), 12.0)
	drone.movement.face_direction(drone.roll_direction, delta, 3.0)


## A saguaro in the way is about to fall; it does not stop the ball.
func _will_flatten(drone: TumbleDroneEnemy) -> bool:
	for i in drone.get_slide_collision_count():
		var cover := drone.get_slide_collision(i).get_collider() as ShadeCover
		if cover != null and cover.breakable:
			return true
	return false
