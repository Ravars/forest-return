class_name CentipedeHitReactState
extends CentipedeState


func _begin(_context: Dictionary) -> void:
	boss.anim_controller.play_scaled_to_duration(&"Hit_React", boss.stats.hit_react_duration, 0.03, true)


func _tick(_delta: float) -> void:
	if elapsed >= boss.stats.hit_react_duration:
		state_machine.transition_to(&"Idle_CoilBreath")
