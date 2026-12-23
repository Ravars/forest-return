extends EnemyState
## Flinch from a hit that got around the wall.

var aegis: AegisCanisterEnemy
var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	_remaining = aegis.stats.hit_react_duration
	aegis.movement.stop_horizontal()
	aegis.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle")
