class_name ScrapMagpieDeathState
extends EnemyState
## Spins out of the air. Scrap it still held bursts among its friends.

const CRASH_TIME := 0.5

var _elapsed: float = 0.0
var _crashed: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed = 0.0
	_crashed = false
	var hit: HitData = context.get("hit_data", null)
	magpie.burst_load(hit.source if hit != null and is_instance_valid(hit.source) else null)
	magpie.movement.halt_immediately()
	magpie.land()
	magpie.anim_controller.play_scaled_to_duration(&"Death", magpie.stats.death_duration, 0.05, true)
	magpie.emit_vfx_event(&"magpie_death", {})


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed += delta
	if not _crashed and _elapsed >= CRASH_TIME:
		_crashed = true
		magpie.emit_vfx_event(&"magpie_crash", {})
	if _elapsed >= magpie.stats.death_duration and magpie.free_on_death:
		magpie.queue_free()
