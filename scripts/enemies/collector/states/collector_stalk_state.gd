class_name CollectorStalkState
extends CollectorState
## Long steps towards the player, a little to one side, until an attack is ready.

const NEAR := 3.6
## How fast the walk clip covers the floor.
const CLIP_SPEED := 2.8

var _side: float = 1.0


func _begin(_context: Dictionary) -> void:
	_side = [-1.0, 1.0].pick_random()
	play(&"Idle", 0.15)


func _tick(delta: float) -> void:
	if not collector.sensor.has_valid_target():
		collector.movement.stop_horizontal()
		collector.anim_controller.play(&"Idle", 0.2)
		return
	var way := collector.sensor.get_direction_to_target()
	collector.movement.face_direction(way, delta)
	var attack := collector.brain.pick()
	if attack != &"":
		state_machine.transition_to(attack, {"first": true})
		return
	var aside := Vector3(-way.z, 0.0, way.x) * _side
	var near := collector.sensor.get_distance_to_target() < NEAR
	var go := (aside if near else way + aside * 0.35).normalized()
	collector.movement.set_move_direction((go + collector.movement.compute_cover_avoidance()).normalized(), 0.55 if near else 1.0)
	var speed := Vector2(collector.velocity.x, collector.velocity.z).length()
	if speed < 0.4:
		collector.anim_controller.play(&"Idle", 0.2)
	else:
		collector.anim_controller.play(&"Walk", 0.15, clampf(speed / CLIP_SPEED, 0.6, 2.0))
