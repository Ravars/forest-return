extends EnemyState
## The generator overloads, the drum bursts and the lily inside floats free.

const BURST_TIME := 0.36

var aegis: AegisCanisterEnemy
var _elapsed: float = 0.0
var _burst: bool = false


func enter(_context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	_elapsed = 0.0
	_burst = false
	aegis.drop_barrier()
	aegis.movement.halt_immediately()
	aegis.anim_controller.play(&"Death", 0.05)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _burst and _elapsed >= BURST_TIME:
		_burst = true
		aegis.spawn_death_vfx()
	if _elapsed >= aegis.stats.death_duration and aegis.free_on_death:
		aegis.queue_free()
