class_name ValveMonkDeathState
extends EnemyState
## The wheel pops off and rolls away; the robe folds up. Vents not yet turned gold shut at once.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var monk := enemy as ValveMonkEnemy
	_elapsed = 0.0
	if monk.has_open_sequence():
		monk.vents.close()
	monk.movement.halt_immediately()
	monk.anim_controller.play_scaled_to_duration(&"Death", monk.stats.death_duration, 0.04, true)
	monk.emit_vfx_event(&"monk_death", {})


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= enemy.stats.death_duration and (enemy as ValveMonkEnemy).free_on_death:
		enemy.queue_free()
