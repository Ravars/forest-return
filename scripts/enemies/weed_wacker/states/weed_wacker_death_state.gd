class_name WeedWackerDeathState
extends EnemyState
## 0.90s Terminal Scrap Collapse.
## Disables all hit/hurtboxes, emits oil smoke + cyan coolant puddle VFX event.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed = 0.0
	_finished = false

	ww.cancel_flinch()
	ww.disable_combat_collisions()
	ww.set_charge_rail_visible(false)
	ww.model_root.rotation.y = 0.0
	ww.health.damage_multiplier = 1.0
	ww.movement.halt_immediately()

	ww.anim_controller.play_scaled_to_duration(
		&"Death",
		ww.stats.death_duration,
		0.05,
		true
	)
	ww.emit_vfx_event(&"weed_wacker_death", {
		"coolant_color": Color.html("#4AC8D9"),
		"smoke_color": Color.html("#1E1D1B"),
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var ww := enemy as WeedWackerEnemy
	_elapsed += delta
	if _elapsed >= ww.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if ww.free_on_death:
			ww.queue_free()
