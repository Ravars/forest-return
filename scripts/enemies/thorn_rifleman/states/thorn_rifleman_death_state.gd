extends EnemyState
## Tripod folds and the captive flower goes free.

const RELEASE_TIME := 0.5

var rifleman: ThornRiflemanEnemy
var _elapsed: float = 0.0
var _released: bool = false


func enter(_context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_elapsed = 0.0
	_released = false
	rifleman.movement.halt_immediately()
	rifleman.sight.hide_line()
	rifleman.anim_controller.play(&"Death", 0.05)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _released and _elapsed >= RELEASE_TIME:
		_released = true
		rifleman.spawn_death_vfx()
	if _elapsed >= rifleman.stats.death_duration and rifleman.free_on_death:
		rifleman.queue_free()
