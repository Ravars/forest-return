class_name JunkHermitNakedRunState
extends EnemyState
## Runs for the nearest crate or barrel; with none in reach it runs from the player, then digs.

const REACH := 1.15

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	enemy.anim_controller.play(&"Naked_Run", 0.08)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var hermit := enemy as JunkHermitEnemy
	var data := hermit.hermit_data
	_elapsed += delta
	if not hermit.ai.can_still_take(hermit.ai.wanted):
		hermit.ai.wanted = hermit.ai.find_prop() if _elapsed < data.seek_timeout else null
	var direction: Vector3
	if hermit.ai.wanted != null:
		direction = hermit.ai.wanted.global_position - hermit.global_position
		direction.y = 0.0
		if direction.length() <= REACH:
			state_machine.transition_to(&"Wear_Struggle", {"prop": true})
			return
		if _elapsed >= data.seek_timeout:
			hermit.ai.wanted = null
			state_machine.transition_to(&"Dig")
			return
		direction = direction.normalized()
		# Close to the prop the prop itself would count as an obstacle.
		if hermit.global_position.distance_to(hermit.ai.wanted.global_position) > 2.6:
			direction += hermit.movement.compute_cover_avoidance()
	else:
		if _elapsed >= data.flee_time:
			state_machine.transition_to(&"Dig")
			return
		direction = -hermit.sensor.get_direction_to_target() if hermit.sensor.has_valid_target() else hermit.movement.get_forward()
		direction += hermit.movement.compute_pack_separation()
	hermit.movement.set_move_direction(direction, data.naked_speed_factor)
	hermit.movement.face_direction(direction, delta, 1.6)
