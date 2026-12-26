class_name PackPacing
extends RefCounted
## Central resettable cooldown registry for pack-staggered enemy attacks.
## Replaces scattered per-class `static var _last_*_frame` counters so room transitions,
## new runs, and headless tests can reset all enemy pack pacing state in one call.

const INITIAL_FRAME := -100000

static var _last_frames: Dictionary = {}
static var _last_actors: Dictionary = {}


static func reset() -> void:
	_last_frames.clear()
	_last_actors.clear()


static func last_frame(key: StringName) -> int:
	return int(_last_frames.get(key, INITIAL_FRAME))


static func seconds_since(key: StringName) -> float:
	var last := last_frame(key)
	if last == INITIAL_FRAME:
		return INF
	return float(Engine.get_physics_frames() - last) / float(Engine.physics_ticks_per_second)


static func is_ready(key: StringName, stagger_seconds: float) -> bool:
	return seconds_since(key) >= stagger_seconds


static func mark(key: StringName, actor: Object = null) -> void:
	_last_frames[key] = Engine.get_physics_frames()
	if actor != null:
		_last_actors[key] = actor.get_instance_id()


static func last_actor_id(key: StringName) -> int:
	return int(_last_actors.get(key, 0))
