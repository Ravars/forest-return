class_name BarkGolemSlamRecoveryState
extends EnemyState
## 0.65s Recovery / Punish Window: Slowly hauls heavy fists up out of the floor (shield down).

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	golem.set_frontal_block_active(false)
	golem.movement.halt_immediately()
	golem.start_attack_cooldown(golem.combat_data.cooldown)
	golem.anim_controller.play_scaled_to_duration(
		&"Slam_Recovery",
		golem.combat_data.slam_recovery_duration,
		0.05,
		true
	)


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed += delta
	if _elapsed >= golem.combat_data.slam_recovery_duration:
		golem.start_state_delay()
		state_machine.transition_to(&"Move_Stomp")
