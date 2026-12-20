class_name BarkGolemDeathLiberationState
extends EnemyState
## 1.10s Botanical Liberation Death:
## Exo-suit bolts pop loose as the core tree trunk blossoms with emerald foliage & golden spores.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	_finished = false

	golem.set_frontal_block_active(false)
	golem.disable_combat_collisions()
	golem.slam_hitbox.deactivate()
	golem.shield_bash_hitbox.deactivate()
	golem.set_slam_wedge_visible(false)
	golem.health.damage_multiplier = 1.0
	golem.movement.halt_immediately()

	golem.anim_controller.play_scaled_to_duration(
		&"Death_Liberation",
		golem.stats.death_duration,
		0.05,
		true
	)
	golem.emit_vfx_event(&"bark_golem_death_liberation", {
		"foliage_color": BarkGolemEnemy.COLOR_FOLIAGE_GREEN,
		"spore_color": BarkGolemEnemy.COLOR_GUARD_BREAK_YELLOW,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var golem := enemy as BarkGolemEnemy
	_elapsed += delta
	if _elapsed >= golem.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if golem.free_on_death:
			golem.queue_free()
