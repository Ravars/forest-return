class_name PitcherMortarDeathState
extends EnemyState
## 0.90s Botanical Liberation: Pitcher vessel ruptures cleanly, harmless lime-gold nectar floats up.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	_finished = false

	mortar.clear_target_rings()
	mortar.disable_combat_collisions()
	mortar.movement.halt_immediately()

	mortar.anim_controller.play_scaled_to_duration(
		&"Death",
		mortar.stats.death_duration,
		0.05,
		true
	)
	mortar.emit_vfx_event(&"pitcher_mortar_death", {
		"nectar_color": PitcherMortarEnemy.COLOR_ACID_GLOW,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var mortar := enemy as PitcherMortarEnemy
	_elapsed += delta
	if _elapsed >= mortar.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if mortar.free_on_death:
			mortar.queue_free()
