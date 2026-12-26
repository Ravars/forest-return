class_name TumbleDroneRollStopState
extends EnemyState
## Skids to a halt at the end of its lane.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var drone := enemy as TumbleDroneEnemy
	_remaining = drone.drone_data.stop_duration
	drone.movement.stop_horizontal()
	drone.anim_controller.play_scaled_to_duration(&"Roll_Stop", _remaining, 0.05, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Drift")
