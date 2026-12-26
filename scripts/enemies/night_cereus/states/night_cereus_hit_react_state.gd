class_name NightCereusHitReactState
extends EnemyState
## A heavy blow makes it lose its aim.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_remaining = enemy.stats.hit_react_duration
	(enemy as NightCereusEnemy).set_closed(false)
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle_Open")
