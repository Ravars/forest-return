class_name Grove
extends RefCounted
## What the trees at home do for a run. Grown trees help a little, each after its kind, once the Gardener is home to
## tend them. Rare trees grow from seeds found in runs. Each adds two powers to the pool (PowerData.needs_tree), and
## after its first run it bears fruit: whoever carries one is offered a power of that tree first.

const NEEDLE_PINE := &"needle_pine"
const HONEY_FIG := &"honey_fig"
const TAR_CYPRESS := &"tar_cypress"

const WILLOW_HEALTH := 2.0
const MAPLE_HEALING := 0.02
const BLOSSOM_CHANCE := 0.01

## In the order of their platforms. `color` is their light, their runes and their name.
const RARE: Array[StringName] = [NEEDLE_PINE, HONEY_FIG, TAR_CYPRESS]
const INFO := {
	NEEDLE_PINE: {"title": "NEEDLE PINE", "powers": [&"needle_fan", &"root_thread"], "fruit": "NEEDLE CONE", "color": Color("#B6F24A"),
		"scene": preload("res://assets/environment/hub/Hub_Tree_NeedlePine.glb"), "where": "Look inside the sealed cages"},
	HONEY_FIG: {"title": "HONEY FIG", "powers": [&"overflow", &"drifting_spore"], "fruit": "HONEY FIG", "color": Color("#FFC23D"),
		"scene": preload("res://assets/environment/hub/Hub_Tree_HoneyFig.glb"), "where": "Look in the Sorting Annex on Floor 1"},
	TAR_CYPRESS: {"title": "TAR CYPRESS", "powers": [&"tar_grave", &"undertow"], "fruit": "TAR DROP", "color": Color("#B46CFF"),
		"scene": preload("res://assets/environment/hub/Hub_Tree_TarCypress.glb"), "where": "Behind a danger door, Floor 2 or higher"},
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


## The tree whose fruit this player carries into runs, or empty.
static func carried(player_index: int) -> StringName:
	var tree := HubGarden.fruit(player_index)
	return tree if bears_fruit(tree) else &""


static func bears_fruit(tree: StringName) -> bool:
	return tree in RARE and HubGarden.rare_age(tree) >= HubGarden.YOUNG_AGE


## The fruit works until the first power of the run is taken.
static func is_fruit_fresh(player_index: int) -> bool:
	return carried(player_index) != &"" and RunPowers.get_owned(player_index).is_empty()


static func power_names(tree: StringName) -> String:
	var names := (INFO[tree]["powers"] as Array).map(func(id: StringName) -> String: return UITokens.as_name(PowerCatalog.find(id).title))
	return " and ".join(names)
