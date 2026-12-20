class_name BroodHopperDeathState
extends EnemyState

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	_finished = false
	hopper.disable_combat_collisions()
	hopper.tongue_hitbox.deactivate()
	hopper.movement.halt_immediately()
	hopper.anim_controller.play_scaled_to_duration(&"Death", hopper.stats.death_duration, 0.05, true)


func physics_update(delta: float) -> void:
	if _finished:
		return
	var hopper := enemy as BroodHopperEnemy
	_elapsed += delta
	if _elapsed >= hopper.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if hopper.free_on_death:
			hopper.queue_free()
