class_name TumbleDroneHitReactState
extends EnemyState
## Bounces off the blow.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var drone := enemy as TumbleDroneEnemy
	_remaining = drone.stats.hit_react_duration
	drone.movement.stop_horizontal()
	drone.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Drift")
