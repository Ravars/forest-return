class_name ScrapIsopodDeathState
extends EnemyState
## 0.75s Upside-Down Scrap Death (terminal state).

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	_finished = false

	isopod.set_armored_curl(false)
	isopod.health.damage_multiplier = 1.0
	isopod.disable_combat_collisions()
	isopod.movement.halt_immediately()

	isopod.anim_controller.play_scaled_to_duration(
		&"Death",
		isopod.stats.death_duration,
		0.05,
		true
	)
	isopod.emit_vfx_event(&"scrap_isopod_death", {
		"smoke_color": Color.html("#1E1D1B"),
		"is_botanical_hybrid": false,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta
	if _elapsed >= isopod.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if isopod.free_on_death:
			isopod.queue_free()
