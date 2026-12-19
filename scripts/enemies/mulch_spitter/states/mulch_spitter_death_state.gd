class_name MulchSpitterDeathState
extends EnemyState
## 0.80s Botanical Liberation Death.
## Thruster cuts out, chassis crashes, and glowing green moss-spores drift upward.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed = 0.0
	_finished = false

	spitter.disable_combat_collisions()
	spitter.hide_landing_reticle()
	spitter.movement.halt_immediately()

	spitter.anim_controller.play_scaled_to_duration(
		&"Death",
		spitter.stats.death_duration,
		0.05,
		true
	)
	spitter.emit_vfx_event(&"botanical_liberation_death", {
		"spore_color": Color.html("#8BD42A"),
		"is_botanical_hybrid": true,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var spitter := enemy as MulchSpitterEnemy
	_elapsed += delta
	if _elapsed >= spitter.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if spitter.free_on_death:
			spitter.queue_free()
