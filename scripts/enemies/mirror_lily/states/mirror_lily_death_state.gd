class_name MirrorLilyDeathState
extends EnemyState
## The pad topples out of its yoke and shatters.

const CRASH_TIME := 0.55

var _elapsed: float = 0.0
var _crashed: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	_elapsed = 0.0
	_crashed = false
	lily.is_turned = false
	lily.movement.halt_immediately()
	lily.anim_controller.play_scaled_to_duration(&"Death", lily.stats.death_duration, 0.05, true)
	lily.emit_vfx_event(&"lily_death", {})


func physics_update(delta: float) -> void:
	var lily := enemy as MirrorLilyEnemy
	_elapsed += delta
	if not _crashed and _elapsed >= CRASH_TIME:
		_crashed = true
		lily.vfx.show_cracks(3)
		lily.emit_vfx_event(&"lily_crash", {})
	if _elapsed >= lily.stats.death_duration and lily.free_on_death:
		lily.queue_free()
