class_name HarvesterWallCrashState
extends HarvesterState
## Baited into a wall: stunned and taking extra damage. Ends the attack string.


func _begin(_context: Dictionary) -> void:
	boss.ai.reset_string()
	boss.set_damage_bonus(data.wall_crash_damage_multiplier)
	boss.show_callout("CRASH!", HarvesterBoss.COLOR_AMBER)
	boss.anim_controller.play_scaled_to_duration(&"Wall_Crash", data.wall_crash_duration, 0.03, true)


func exit() -> void:
	boss.set_damage_bonus(1.0)


func _tick(_delta: float) -> void:
	if elapsed >= data.wall_crash_duration:
		state_machine.transition_to(&"Idle")
