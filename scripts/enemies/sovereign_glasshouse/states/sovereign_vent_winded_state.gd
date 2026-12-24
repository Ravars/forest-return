class_name SovereignVentWindedState
extends SovereignState
## Out of breath after an attack string: the opening to hit it.


func _begin(_context: Dictionary) -> void:
	boss.set_damage_override(data.vent_damage_multiplier)
	boss.anim_controller.play(&"Vent_Loop", 0.25, 1.0, true)


func exit() -> void:
	boss.set_damage_override(0.0)


func _tick(_delta: float) -> void:
	if elapsed >= data.vent_duration:
		boss.ai.reset_string()
		state_machine.transition_to(&"Idle")
