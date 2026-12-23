class_name CentipedeVentWindedState
extends CentipedeState
## End of every attack string: the boss pants and vents steam, open to a full combo.


func _begin(_context: Dictionary) -> void:
	boss.set_damage_override(boss.get_base_damage_multiplier() + data.winded_bonus_damage)
	boss.anim_controller.play(&"Vent_Winded", 0.18)


func exit() -> void:
	boss.set_damage_override(0.0)


func _tick(_delta: float) -> void:
	if elapsed >= float(phase_value(data.winded_duration)):
		boss.ai.reset_string()
		state_machine.transition_to(&"Idle_CoilBreath")
