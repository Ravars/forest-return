class_name CollectorIntroState
extends CollectorState
## It gets up from the landing, tips its hat and opens its arms: time to look at it before the fight.


func _begin(_context: Dictionary) -> void:
	collector.movement.stop_horizontal()
	play(&"Intro", 0.0)


func _tick(delta: float) -> void:
	face_target(delta)
	if elapsed >= 1.6:
		state_machine.transition_to(&"Stalk")
