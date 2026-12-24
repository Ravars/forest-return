class_name PowerCatalog
extends Resource
## Every power that can appear in a run. New powers are added to resources/powers/power_catalog.tres.

const PATH := "res://resources/powers/power_catalog.tres"

@export var powers: Array[PowerData] = []


## Kept, or every call would read all powers from disk again.
static var _loaded: PowerCatalog = null


static func all() -> Array[PowerData]:
	if _loaded == null:
		_loaded = load(PATH) as PowerCatalog
	return _loaded.powers


static func find(id: StringName) -> PowerData:
	for power in all():
		if power.id == id:
			return power
	return null
