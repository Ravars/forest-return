class_name OasisStormCallState
extends OasisState
## Phase 2 begins: it spins its leaves like a fan until the sand covers the room, then goes under.


func _begin(_context: Dictionary) -> void:
	boss.hurtbox.invulnerable = true
	boss.anim_controller.play_scaled_to_duration(&"Storm_Call", data.storm_call_duration, 0.1, true)
	boss.vfx.weather.set_storm(1.0, data.storm_call_duration)
	boss.show_callout("FOLLOW THE GLOW", OasisEngineBoss.COLOR_WATER)


func exit() -> void:
	boss.hurtbox.invulnerable = boss.health.is_dead


func _tick(_delta: float) -> void:
	if elapsed >= data.storm_call_duration:
		state_machine.transition_to(&"Storm_Hunt")
