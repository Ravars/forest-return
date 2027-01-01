class_name PowerCatalog
extends Resource
## Every power that can appear in a run. New powers are added to resources/powers/power_catalog.tres.

const PATH := "res://resources/powers/power_catalog.tres"

@export var powers: Array[PowerData] = []
## Changes to one form's weapon. Never offered as a normal power; RunPowers.roll_grafts() deals them.
@export var grafts: Array[PowerData] = []


## Kept, or every call would read all powers from disk again.
static var _loaded: PowerCatalog = null


static func all() -> Array[PowerData]:
	return _get_loaded().powers


static func all_grafts() -> Array[PowerData]:
	return _get_loaded().grafts


static func _get_loaded() -> PowerCatalog:
	if _loaded == null:
		_loaded = load(PATH) as PowerCatalog
	return _loaded


static func find(id: StringName) -> PowerData:
	for power in all():
		if power.id == id:
			return power
	for graft in all_grafts():
		if graft.id == id:
			return graft
	return null
