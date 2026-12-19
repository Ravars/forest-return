class_name WeedWackerWallCrashRecoverState
extends EnemyState
## 0.40s Reset Warning before resuming Move_Walk.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_elapsed = 0.0
	ww.movement.halt_immediately()
	ww.start_attack_cooldown(attack.cooldown)
	ww.anim_controller.play_scaled_to_duration(
		&"WallCrash_Recover",
		attack.wall_crash_recover_duration,
		0.06,
		true
	)
	ww.emit_vfx_event(&"wall_crash_recover", {})


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed += delta
	if _elapsed >= ww.charge_attack.wall_crash_recover_duration:
		if ww.ai.should_pursue():
			state_machine.transition_to(&"Move_Walk")
		else:
			state_machine.transition_to(&"Idle")
