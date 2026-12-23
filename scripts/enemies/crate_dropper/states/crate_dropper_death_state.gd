class_name CrateDropperDeathState
extends EnemyState
## Falls out of the air. A load it still held comes down with it, on its friends only.

const CRASH_TIME := 0.42

var _elapsed: float = 0.0
var _crashed: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var dropper := enemy as CrateDropperEnemy
	_elapsed = 0.0
	_crashed = false
	var hit: HitData = context.get("hit_data", null)
	var by: Node = hit.source if hit != null and is_instance_valid(hit.source) else dropper
	dropper.release_load(dropper.global_position, by)
	dropper.movement.halt_immediately()
	dropper.set_flight_height(-0.75)
	dropper.anim_controller.play_scaled_to_duration(&"Death", dropper.stats.death_duration, 0.05, true)
	dropper.emit_vfx_event(&"drone_death", {})


func physics_update(delta: float) -> void:
	var dropper := enemy as CrateDropperEnemy
	_elapsed += delta
	if not _crashed and _elapsed >= CRASH_TIME:
		_crashed = true
		dropper.emit_vfx_event(&"drone_crash", {})
	if _elapsed >= dropper.stats.death_duration and dropper.free_on_death:
		dropper.queue_free()
