class_name LotusTenderSanctuaryCloseState
extends EnemyState
## Folds up and catches its breath.

const DURATION := 0.5

var _left: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_left = DURATION
	enemy.anim_controller.play_scaled_to_duration(&"Sanctuary_Close", DURATION, 0.08, true)
	enemy.start_attack_cooldown((enemy as LotusTenderEnemy).tender_data.sanctuary_cooldown)


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		state_machine.transition_to(&"Move_Follow")
