extends EnemyState
## Short flinch while it is not committed to a shot.

var rifleman: ThornRiflemanEnemy
var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_remaining = rifleman.stats.hit_react_duration
	rifleman.movement.stop_horizontal()
	rifleman.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle")
