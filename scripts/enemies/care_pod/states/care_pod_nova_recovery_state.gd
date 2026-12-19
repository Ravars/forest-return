class_name CarePodNovaRecoveryState
extends EnemyState
## 0.35s Post-Burst Settle. Checks proximity to decide between Hop_Takeoff or Idle.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	pod.movement.stop_horizontal()
	pod.start_attack_cooldown(pod.nova_attack.cooldown)
	pod.anim_controller.play_scaled_to_duration(
		&"Nova_Recovery",
		pod.nova_attack.nova_recovery_duration,
		0.05,
		true
	)


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed += delta
	if _elapsed >= pod.nova_attack.nova_recovery_duration:
		if pod.ai.is_player_too_close():
			state_machine.transition_to(&"Hop_Takeoff")
		else:
			state_machine.transition_to(&"Idle")
