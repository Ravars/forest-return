class_name MulchSpitterAttackReloadState
extends EnemyState
## 0.45s Post-Throw Recovery.
## Stationary vulnerability window before resuming Move_Glide (>50%) or Move_GroundedHobble (<=50%).

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed = 0.0
	spitter.movement.stop_horizontal()
	spitter.ai.release_claim()
	spitter.start_attack_cooldown(spitter.lob_attack.cooldown)
	spitter.anim_controller.play_scaled_to_duration(
		&"Attack_Reload",
		spitter.lob_attack.reload_duration,
		0.05,
		true
	)
	spitter.emit_vfx_event(&"sludge_reload_bubble", {})


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed += delta
	if _elapsed >= spitter.lob_attack.reload_duration:
		if spitter.ai.should_pursue():
			state_machine.transition_to(spitter.ai.get_locomotion_state_name())
		else:
			state_machine.transition_to(&"Idle_Hover")
