class_name CompactorAttackRecoveryState
extends EnemyState
## 0.30s Post-Leap Settle.
## Zero mobility, zero armor (clean counter-slash punish window).
## After a missed bite the jaws are planted in the floor: longer, and it takes extra damage.

var _elapsed: float = 0.0
var _duration: float = 0.3
var _stuck: bool = false


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	compactor.movement.stop_horizontal()
	compactor.start_attack_cooldown(compactor.leap_bite_attack.cooldown)
	_stuck = context.get("missed", false)
	if _stuck:
		_duration = compactor.pack_data.stuck_duration
		compactor.movement.halt_immediately()
		compactor.health.damage_multiplier = compactor.pack_data.stuck_damage_multiplier
		compactor.anim_controller.play(&"Idle", 0.05, 2.6, true)
		compactor.bite_missed.emit()
		compactor.emit_vfx_event(&"jaws_stuck", {})
	else:
		_duration = compactor.leap_bite_attack.recovery_duration
		compactor.anim_controller.play_scaled_to_duration(&"Attack_Recovery", _duration, 0.05, true)


func exit() -> void:
	var compactor := enemy as CompactorEnemy
	compactor.health.damage_multiplier = 1.0
	compactor.model_root.rotation = Vector3.ZERO


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed += delta
	if _stuck:
		# Nose down, tugging harder and harder until it pops free.
		var f := clampf(_elapsed / _duration, 0.0, 1.0)
		compactor.model_root.rotation = Vector3(-0.42 * (1.0 - smoothstep(0.82, 1.0, f)), 0.0, sin(_elapsed * 34.0) * 0.10 * f)
	if _elapsed >= _duration:
		if compactor.ai.should_pursue():
			state_machine.transition_to(&"Move_Roll")
		else:
			state_machine.transition_to(&"Idle")
