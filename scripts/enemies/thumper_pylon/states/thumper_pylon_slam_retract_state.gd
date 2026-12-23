class_name ThumperPylonSlamRetractState
extends EnemyState
## Winches the weight back up. The window to come in through the rings and hit it.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed = 0.0
	pylon.anim_controller.play_scaled_to_duration(&"Slam_Retract", pylon.beat_data.retract_duration, 0.05, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as ThumperPylonEnemy).beat_data.retract_duration:
		state_machine.transition_to(&"Idle")
