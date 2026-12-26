class_name TumbleDroneDeathState
extends EnemyState
## The cage falls open and the eye drops out.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	enemy.movement.halt_immediately()
	enemy.anim_controller.play_scaled_to_duration(&"Death", enemy.stats.death_duration, 0.04, true)
	enemy.emit_vfx_event(&"death", {})


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= enemy.stats.death_duration and (enemy as TumbleDroneEnemy).free_on_death:
		enemy.queue_free()
