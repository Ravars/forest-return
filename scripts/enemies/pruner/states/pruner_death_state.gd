class_name PrunerDeathState
extends EnemyState
## 0.80s Hydraulic Blowout & Collapse:
## Disables all hit/hurtboxes and folds sideways onto the floor.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed = 0.0
	_finished = false

	pruner.disable_combat_collisions()
	pruner.xslash_hitbox.deactivate()
	pruner.quick_snip_hitbox.deactivate()
	pruner.set_dash_lane_visible(false)
	pruner.movement.halt_immediately()

	pruner.anim_controller.play_scaled_to_duration(
		&"Death",
		pruner.stats.death_duration,
		0.05,
		true
	)
	pruner.emit_vfx_event(&"pruner_death", {
		"smoke_color": Color.html("#1E1D1B"),
		"brass_color": Color.html("#B8924A"),
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var pruner := enemy as PrunerEnemy
	_elapsed += delta
	if _elapsed >= pruner.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if pruner.free_on_death:
			pruner.queue_free()
