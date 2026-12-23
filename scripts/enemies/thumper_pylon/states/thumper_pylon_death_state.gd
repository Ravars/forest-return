class_name ThumperPylonDeathState
extends EnemyState
## Its legs give way. Killed with the weight up, that weight still comes down, on its friends.

const CRASH_TIME := 0.62

var _elapsed: float = 0.0
var _crashed: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed = 0.0
	_crashed = false
	pylon.cancel_rings()
	if pylon.died_pounding:
		var hit: HitData = context.get("hit_data", null)
		pylon.drop_weight(hit.source if hit != null and is_instance_valid(hit.source) else null)
	pylon.movement.halt_immediately()
	pylon.anim_controller.play_scaled_to_duration(&"Death", pylon.stats.death_duration, 0.05, true)


func physics_update(delta: float) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed += delta
	if not _crashed and _elapsed >= CRASH_TIME:
		_crashed = true
		pylon.emit_vfx_event(&"pylon_crash", {})
	if _elapsed >= pylon.stats.death_duration and pylon.free_on_death:
		pylon.queue_free()
