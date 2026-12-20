class_name CentipedeHitReactState
extends EnemyState

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	boss.anim_controller.play_scaled_to_duration(&"Hit_React", boss.stats.hit_react_duration, 0.03, true)


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if _elapsed >= boss.stats.hit_react_duration:
		state_machine.transition_to(&"Idle_CoilBreath")
