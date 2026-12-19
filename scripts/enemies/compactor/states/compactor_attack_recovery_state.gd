class_name CompactorAttackRecoveryState
extends EnemyState
## 0.30s Post-Leap Settle.
## Zero mobility, zero armor (clean counter-slash punish window).

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	compactor.movement.stop_horizontal()
	compactor.start_attack_cooldown(compactor.leap_bite_attack.cooldown)
	compactor.anim_controller.play_scaled_to_duration(
		&"Attack_Recovery",
		compactor.leap_bite_attack.recovery_duration,
		0.05,
		true
	)


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed += delta
	if _elapsed >= compactor.leap_bite_attack.recovery_duration:
		if compactor.ai.should_pursue():
			state_machine.transition_to(&"Move_Roll")
		else:
			state_machine.transition_to(&"Idle")
