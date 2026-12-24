class_name LotusTenderDeathState
extends EnemyState
## Folds its legs outwards and lets its petals go.

const CRASH_TIME := 0.62

var _elapsed: float = 0.0
var _crashed: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_crashed = false
	enemy.movement.halt_immediately()
	enemy.anim_controller.play_scaled_to_duration(&"Death", enemy.stats.death_duration, 0.05, true)
	enemy.emit_vfx_event(&"tender_death")


func physics_update(delta: float) -> void:
	_elapsed += delta
	enemy.movement.stop_horizontal()
	if not _crashed and _elapsed >= CRASH_TIME:
		_crashed = true
		enemy.emit_vfx_event(&"tender_crash")
	if _elapsed >= enemy.stats.death_duration and (enemy as LotusTenderEnemy).free_on_death:
		enemy.queue_free()
