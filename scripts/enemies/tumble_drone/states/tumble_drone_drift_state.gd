class_name TumbleDroneDriftState
extends EnemyState
## Blows along towards the player like any tumbleweed.

const KEEP_AWAY := 3.5


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Drift", 0.1)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var drone := enemy as TumbleDroneEnemy
	if not drone.sensor.is_aggroed or not drone.sensor.has_valid_target():
		state_machine.transition_to(&"Idle")
		return
	if drone.should_roll():
		state_machine.transition_to(&"Roll_Windup")
		return
	var toward := drone.sensor.get_direction_to_target()
	var direction := toward if drone.sensor.get_distance_to_target() > KEEP_AWAY else -toward
	direction += drone.movement.compute_pack_separation()
	drone.movement.set_move_direction(direction)
	drone.movement.face_direction(direction, delta)
