class_name CentipedeWallCrashState
extends CentipedeState
## Punish window for baiting a charge into something solid (or derailing the rush).


func _begin(_context: Dictionary) -> void:
	boss.deactivate_all_attack_hitboxes()
	boss.set_damage_override(maxf(data.wall_crash_damage_multiplier, boss.get_base_damage_multiplier() + 0.1))
	boss.ai.lock_attack(&"Mandible_SnapLunge", data.crash_charge_lockout)
	boss.ai.lock_attack(&"Slither_Rush", data.crash_charge_lockout)
	boss.movement.apply_impulse(-boss.movement.get_forward() * 4.0, 0.0, 14.0)
	boss.anim_controller.play_scaled_to_duration(&"Wall_Crash", data.wall_crash_duration, 0.04, true)


func exit() -> void:
	boss.set_damage_override(0.0)


func _tick(_delta: float) -> void:
	if elapsed >= data.wall_crash_duration:
		boss.ai.reset_string()
		state_machine.transition_to(&"Idle_CoilBreath")
