class_name TimeScaleCoordinator
extends RefCounted
## Priority-based, keyed Engine.time_scale coordinator.
## Prevents co-op CombatJuiceControllers, boss slow-motion (SovereignVfxController),
## and PerformanceDirector shader warmup from overwriting each other's Engine.time_scale.
## Highest priority wins; ties take the lowest (slowest) requested scale.

static var _locks: Dictionary = {}


static func request(key: StringName, scale: float, priority: int = 0) -> void:
	_locks[key] = {"scale": maxf(scale, 0.0), "priority": priority}
	_apply()


static func release(key: StringName) -> void:
	if _locks.erase(key):
		_apply()


static func clear_all() -> void:
	_locks.clear()
	Engine.time_scale = 1.0


static func _apply() -> void:
	if _locks.is_empty():
		Engine.time_scale = 1.0
		return
	var best_priority := -2147483648
	var best_scale := 1.0
	for entry: Dictionary in _locks.values():
		var prio := int(entry["priority"])
		var sc := float(entry["scale"])
		if prio > best_priority:
			best_priority = prio
			best_scale = sc
		elif prio == best_priority:
			best_scale = minf(best_scale, sc)
	Engine.time_scale = best_scale
