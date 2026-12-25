class_name GlasswingDeathState
extends EnemyState

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	_finished = false
	sk.set_laser_sight_visible(false)
	if sk.ground_shadow != null:
		sk.ground_shadow.visible = false
	sk.disable_combat_collisions()
	sk.dive_hitbox.deactivate()
	sk.movement.halt_immediately()
	sk.anim_controller.play_scaled_to_duration(&"Death", sk.stats.death_duration, 0.05, true)
	sk.emit_vfx_event(&"skimmer_death")


func physics_update(delta: float) -> void:
	if _finished:
		return
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed += delta
	if _elapsed >= sk.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if sk.free_on_death:
			sk.queue_free()
