extends EnemyState
## Hit reaction state for N1 The Sprinkler-Spire.

var spire: SprinklerSpireEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	spire = enemy as SprinklerSpireEnemy
	spire.clear_telegraph_lines()
	spire.movement.halt_immediately()
	_timer = spire.stats.hit_react_duration
	spire.anim_controller.play(&"Hit_React", 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		spire.start_state_delay(0.35)
		state_machine.transition_to(&"Idle")
