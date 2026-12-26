class_name TumbleDroneDizzyState
extends EnemyState
## Its eye still going round: hits hurt more.

func can_be_interrupted_by_light_hit() -> bool:
	return false


var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var drone := enemy as TumbleDroneEnemy
	_remaining = drone.drone_data.dizzy_duration
	drone.is_hit_back = false
	drone.health.damage_multiplier = drone.drone_data.dizzy_damage_multiplier
	drone.movement.halt_immediately()
	drone.anim_controller.play(&"Dizzy", 0.1)


func exit() -> void:
	enemy.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Drift")
