class_name SaguaroBruiserArmBreakState
extends EnemyState
## Reels from losing an arm, whatever it was doing.

var _remaining: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var bruiser := enemy as SaguaroBruiserEnemy
	_remaining = bruiser.bruiser_data.arm_break_duration
	bruiser.movement.halt_immediately()
	bruiser.anim_controller.play_scaled_to_duration(&"Arm_Break", _remaining, 0.03, true)


func exit() -> void:
	enemy.start_attack_cooldown((enemy as SaguaroBruiserEnemy).bruiser_data.attack_cooldown)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle")
