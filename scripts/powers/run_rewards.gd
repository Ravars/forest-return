class_name RunRewards
extends RefCounted
## The kinds of reward a room can hold, and what each looks like on a door and as a pod.

const HEARTWOOD := &"heartwood"
const GROWTH := &"growth"
const GRAFT := &"graft"
const INFO := {
	&"thorn": {"title": "THORN", "color": Color("#FF9FBE"), "icon": preload("res://assets/ui/icon_power_thorn.svg")},
	&"sludge": {"title": "SLUDGE", "color": Color("#D8E04A"), "icon": preload("res://assets/ui/icon_power_sludge.svg")},
	&"sap": {"title": "SAP", "color": Color("#FFD27D"), "icon": preload("res://assets/ui/icon_power_sap.svg")},
	&"spore": {"title": "SPORE", "color": Color("#C79BFF"), "icon": preload("res://assets/ui/icon_power_spore.svg")},
	&"root": {"title": "ROOT", "color": Color("#66FFF0"), "icon": preload("res://assets/ui/icon_power_root.svg")},
	HEARTWOOD: {"title": "HEARTWOOD", "color": Color("#8CFF7A"), "icon": preload("res://assets/ui/icon_power_heartwood.svg")},
	GROWTH: {"title": "GROWTH", "color": Color("#F0EAD6"), "icon": preload("res://assets/ui/icon_power_growth.svg")},
	GRAFT: {"title": "GRAFT", "color": Color("#FFA05C"), "icon": preload("res://assets/ui/icon_power_graft.svg")},
}
const HEARTWOOD_CHANCE := 0.16
const GROWTH_CHANCE := 0.18


static func is_power(id: StringName) -> bool:
	return id in PowerData.FAMILIES


## The door and card colours of the plant, or of the graft, a power belongs to.
static func info_of(power: PowerData) -> Dictionary:
	return INFO[GRAFT] if power.is_graft() else INFO[StringName(power.family)]


static func random_family() -> StringName:
	return PowerData.FAMILIES.pick_random()


## A different reward for every door. Growth only shows up once somebody has a power to improve.
static func roll_for_doors(count: int) -> Array[StringName]:
	var families := PowerData.FAMILIES.duplicate()
	families.shuffle()
	var can_grow := not RunPowers.roll_upgrades(0).is_empty() or not RunPowers.roll_upgrades(1).is_empty()
	var rolled: Array[StringName] = []
	for i in range(count):
		var roll := randf()
		if roll < HEARTWOOD_CHANCE and not HEARTWOOD in rolled:
			rolled.append(HEARTWOOD)
		elif roll > 1.0 - GROWTH_CHANCE and can_grow and not GROWTH in rolled:
			rolled.append(GROWTH)
		else:
			rolled.append(families[i % families.size()])
	return rolled
