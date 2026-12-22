extends EnemyState
## Death state for N1 The Sprinkler-Spire.

var spire: SprinklerSpireEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	spire = enemy as SprinklerSpireEnemy
	spire.is_overheated = false
	spire.clear_telegraph_lines()
	spire.movement.halt_immediately()
	_timer = spire.stats.death_duration
	spire.anim_controller.play(&"Death", 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 and spire.free_on_death:
		spire.queue_free()
