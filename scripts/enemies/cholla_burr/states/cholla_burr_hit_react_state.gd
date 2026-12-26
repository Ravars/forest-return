class_name ChollaBurrHitReactState
extends EnemyState
## Flinches.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var cholla := enemy as ChollaBurrEnemy
	_remaining = cholla.stats.hit_react_duration
	cholla.movement.stop_horizontal()
	cholla.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)
	cholla.show_burrs(cholla.burrs)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Scuttle")
