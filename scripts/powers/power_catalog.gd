class_name PowerCatalog
extends Resource
## Every power that can appear in a run. New powers are added to resources/powers/power_catalog.tres.

const PATH := "res://resources/powers/power_catalog.tres"

@export var powers: Array[PowerData] = []


static func all() -> Array[PowerData]:
	return (load(PATH) as PowerCatalog).powers


static func find(id: StringName) -> PowerData:
	for power in all():
		if power.id == id:
			return power
	return null
