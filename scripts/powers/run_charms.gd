class_name RunCharms
extends RefCounted
## Small things the trader rats sell. They last for the run and add up. RunPowers counts them.

const WHETSTONE := &"whetstone"
const TAR_BARK := &"tar_bark"
const OILED_ROOTS := &"oiled_roots"
const MAGNET := &"magnet"
const SECOND_LIFE := &"second_life"

## `value` is what one adds, `most` how many a player can carry. {v} in `about` becomes the value in percent.
const INFO := {
	WHETSTONE: {"title": "WHETSTONE", "about": "Your hits deal {v}% more damage", "value": 0.10, "most": 3, "price": 60, "color": Color("#FFD24A"), "icon": preload("res://assets/ui/icon_charm_whetstone.svg"), "flavor": "\"Even a root cuts, if you ask it nicely.\""},
	TAR_BARK: {"title": "TAR BARK", "about": "You take {v}% less damage", "value": 0.08, "most": 3, "price": 60, "color": Color("#B8924A"), "icon": preload("res://assets/ui/icon_charm_tar_bark.svg"), "flavor": "\"Smells terrible. That's how you know it's working.\""},
	OILED_ROOTS: {"title": "OILED ROOTS", "about": "You walk {v}% faster", "value": 0.07, "most": 3, "price": 45, "color": Color("#66FFF0"), "icon": preload("res://assets/ui/icon_charm_oiled_roots.svg"), "flavor": "\"Mind the corners.\""},
	MAGNET: {"title": "MAGNET RING", "about": "You find {v}% more scrap", "value": 0.25, "most": 2, "price": 50, "color": Color("#E8A848"), "icon": preload("res://assets/ui/icon_charm_magnet.svg"), "flavor": "\"Pays for itself. Then pays for me.\""},
	SECOND_LIFE: {"title": "PHOENIX SEED", "about": "The next time you would fall, you rise again with half your health", "value": 0.0, "most": 1, "price": 130, "color": Color("#FF9A4A"), "icon": preload("res://assets/ui/icon_revive.svg"), "flavor": "\"Only one per pocket. They fight.\""},
}
## The ones the trader's charm slot picks from.
const COMMON: Array[StringName] = [WHETSTONE, TAR_BARK, OILED_ROOTS, MAGNET]


static func describe(id: StringName) -> String:
	return String(INFO[id]["about"]).replace("{v}", str(roundi(INFO[id]["value"] * 100.0)))


static func can_carry_more(player_index: int, id: StringName) -> bool:
	return RunPowers.charm_count(player_index, id) < int(INFO[id]["most"])
