class_name CentipedeStaggerOverheatState
extends CentipedeState


func _begin(_context: Dictionary) -> void:
	boss.deactivate_all_attack_hitboxes()
	boss.set_damage_override(maxf(data.stagger_damage_multiplier, boss.get_base_damage_multiplier() + 0.1))
	boss.anim_controller.play_scaled_to_duration(&"Stagger_Overheat", data.stagger_overheat_duration, 0.05, true)


func exit() -> void:
	boss.set_damage_override(0.0)


func _tick(_delta: float) -> void:
	if elapsed >= data.stagger_overheat_duration:
		boss.ai.reset_string()
		boss.start_state_delay(0.3)
		state_machine.transition_to(&"Idle_CoilBreath")
