class_name JunkHermitSlamRecoverState
extends EnemyState
## Dazed, shell tipped back: hits reach the crab and hurt more.

var _remaining: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var hermit := enemy as JunkHermitEnemy
	_remaining = hermit.hermit_data.recover_duration
	hermit.is_open = true
	hermit.health.damage_multiplier = hermit.hermit_data.recover_damage_multiplier
	hermit.anim_controller.play_scaled_to_duration(&"Slam_Recover", _remaining, 0.04, true)


func exit() -> void:
	var hermit := enemy as JunkHermitEnemy
	hermit.is_open = false
	hermit.health.damage_multiplier = 1.0
	hermit.start_attack_cooldown(hermit.hermit_data.slam_cooldown)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Hidden")
