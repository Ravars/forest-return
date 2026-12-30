class_name OasisOverheatState
extends OasisState
## Phase 2: after a few attacks in the storm its pressure is spent. The storm drops, and it stands venting:
## the time to hit it.


func _begin(_context: Dictionary) -> void:
	boss.ai.reset_string()
	boss.vfx.splash(1.6)
	boss.vfx.weather.set_storm(0.0, 0.6)
	boss.set_damage_override(data.opening_damage_multiplier)
	boss.anim_controller.play(&"Vent_Loop", 0.2)
	boss.show_callout("OVERHEATED", OasisEngineBoss.COLOR_GOLD)


func exit() -> void:
	boss.set_damage_override(1.0)
	if boss.current_phase == 2 and not boss.health.is_dead:
		boss.vfx.weather.set_storm(1.0, 1.2)


func _tick(_delta: float) -> void:
	if elapsed >= data.storm_clear_time:
		boss.start_state_delay(0.6)
		state_machine.transition_to(&"Idle")
