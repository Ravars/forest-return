class_name Grove
extends RefCounted
## What the trees at home do for a run. Grown trees help a little, each after its kind, once the Gardener is home to
## tend them. Rare trees grow from seeds found in runs, and each adds two powers to the pool (PowerData.needs_tree).

const NEEDLE_PINE := &"needle_pine"
const HONEY_FIG := &"honey_fig"
const TAR_CYPRESS := &"tar_cypress"

const WILLOW_HEALTH := 2.0
const MAPLE_HEALING := 0.02
const BLOSSOM_CHANCE := 0.01

## In the order of their beds. `color` paints the leaves of a tree the hub already has.
const RARE: Array[StringName] = [NEEDLE_PINE, HONEY_FIG, TAR_CYPRESS]
const INFO := {
	NEEDLE_PINE: {"title": "NEEDLE PINE", "powers": [&"needle_fan", &"root_thread"], "color": Color("#4FC3A1"),
		"scene": preload("res://assets/environment/hub/Hub_Tree_Willow.glb"), "where": "Look inside the sealed cages"},
	HONEY_FIG: {"title": "HONEY FIG", "powers": [&"overflow", &"drifting_spore"], "color": Color("#FFC23D"),
		"scene": preload("res://assets/environment/hub/Hub_Tree_Blossom.glb"), "where": "Look in the Sorting Annex on Floor 1"},
	TAR_CYPRESS: {"title": "TAR CYPRESS", "powers": [&"tar_grave", &"undertow"], "color": Color("#6F5A9C"),
		"scene": preload("res://assets/environment/hub/Hub_Tree_Maple.glb"), "where": "Behind a danger door, Floor 2 or higher"},
}


static func is_tended() -> bool:
	return StoryState.count(StoryState.RAT_GARDENER_RESCUED) > 0


static func health() -> float:
	return WILLOW_HEALTH * HubGarden.grown_count(HubBed.Kind.WILLOW) if is_tended() else 0.0


static func healing() -> float:
	return MAPLE_HEALING * HubGarden.grown_count(HubBed.Kind.MAPLE) if is_tended() else 0.0


static func level_2_chance() -> float:
	return BLOSSOM_CHANCE * HubGarden.grown_count(HubBed.Kind.BLOSSOM) if is_tended() else 0.0


## One line for the rings screen.
static func describe() -> String:
	if not is_tended():
		return "Her grown trees could help you too, if somebody were here to tend them."
	return "Grown trees:  +%d max health  ·  healing +%d%%  ·  +%d%% chance of level 2 powers" % [roundi(health()), roundi(healing() * 100.0), roundi(level_2_chance() * 100.0)]


static func power_names(tree: StringName) -> String:
	var names := (INFO[tree]["powers"] as Array).map(func(id: StringName) -> String: return UITokens.as_name(PowerCatalog.find(id).title))
	return " and ".join(names)
