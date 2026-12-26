class_name SaguaroBruiserRecoverState
extends EnemyState
## Heaves itself upright again: its opening after every blow.

var _remaining: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var bruiser := enemy as SaguaroBruiserEnemy
	_remaining = bruiser.bruiser_data.recover_duration
	bruiser.health.damage_multiplier = maxf(bruiser.resting_multiplier(), bruiser.bruiser_data.recover_damage_multiplier)
	bruiser.movement.stop_horizontal()
	bruiser.anim_controller.play_scaled_to_duration(&"Recover", _remaining, 0.08, true)


func exit() -> void:
	var bruiser := enemy as SaguaroBruiserEnemy
	bruiser.health.damage_multiplier = bruiser.resting_multiplier()
	bruiser.start_attack_cooldown(bruiser.bruiser_data.attack_cooldown)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle")
