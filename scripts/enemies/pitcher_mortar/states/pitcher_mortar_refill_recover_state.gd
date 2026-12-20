class_name PitcherMortarRefillRecoverState
extends EnemyState
## 0.65s Recovery / Punish: Lid flops half-closed as vessel refills digestive acid.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	mortar.movement.halt_immediately()
	mortar.start_attack_cooldown(mortar.artillery_data.cooldown)
	mortar.anim_controller.play_scaled_to_duration(
		&"Mortar_RefillRecover",
		mortar.artillery_data.refill_duration,
		0.05,
		true
	)


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed += delta
	if _elapsed >= mortar.artillery_data.refill_duration:
		mortar.start_state_delay()
		state_machine.transition_to(&"Idle")
