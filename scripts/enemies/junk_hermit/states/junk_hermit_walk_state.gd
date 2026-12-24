class_name JunkHermitWalkState
extends EnemyState
## Creeps closer for a moment, then drops flat again.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	enemy.anim_controller.play(&"Walk", 0.1)


func physics_update(delta: float) -> void:
	var hermit := enemy as JunkHermitEnemy
	_elapsed += delta
	if hermit.ai.should_slam():
		state_machine.transition_to(&"Slam_Windup")
		return
	var close := hermit.sensor.get_distance_to_target() <= hermit.hermit_data.trigger_range * 0.8
	if not hermit.ai.is_engaged() or close or _elapsed >= hermit.hermit_data.creep_time:
		state_machine.transition_to(&"Hidden")
		return
	var direction := hermit.sensor.get_direction_to_target()
	hermit.movement.set_move_direction(direction + hermit.movement.compute_pack_separation())
	hermit.movement.face_direction(direction, delta)
