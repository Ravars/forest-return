extends RefCounted
## Chained Story Points for the Dev Console.
## Each point names the point before it (`after`) and lists only what is new.
## Replaying the chain from `new` yields a complete, reproducible sandbox state.

const ORDER: Array[StringName] = [
	&"new",
	&"intro.done",
	&"rescue.done",
	&"pup.ready",
	&"pup.active",
	&"pup.home",
	&"door.ready",
	&"door.home",
	&"boss1.beaten",
	&"blacksmith.ready",
	&"blacksmith.active",
	&"blacksmith.home",
	&"gardener.ready",
	&"gardener.active",
	&"gardener.home",
	&"boss2.beaten",
	&"boss3.beaten",
	&"everything",
]

const FORM_ALIASES := {
	"sprout": PlayerForms.SPROUT,
	"p0": PlayerForms.SPROUT,
	"tank": PlayerForms.TANK,
	"artist": PlayerForms.TANK,
	"p1": PlayerForms.TANK,
	"rose": PlayerForms.ROSE,
	"p2": PlayerForms.ROSE,
	"stalker": PlayerForms.STALKER,
	"p3": PlayerForms.STALKER,
}

const POINTS := {
	&"new": {
		"about": "Brand-new game before the intro.",
		"form": "sprout",
		"scene": "hub",
	},
	&"intro.done": {
		"after": &"new",
		"about": "Intro run finished, before the Bamboo Stalker rescue.",
		"intro_seen": true,
		"form": "sprout",
		"scene": "hub",
	},
	&"rescue.done": {
		"after": &"intro.done",
		"about": "Bamboo Stalker rescued. Ready for Floor 1.",
		"intro_rescued": true,
		"form": "stalker",
		"scene": "hub",
	},
	&"pup.ready": {
		"after": &"rescue.done",
		"about": "2 runs completed. Mother Tree hears the Pup behind the first wall.",
		"facts": {"runs": 2},
		"forget": [&"hub_pup_missing", &"hub_pup_rescued"],
		"form": "stalker",
		"scene": "hub",
	},
	&"pup.active": {
		"after": &"pup.ready",
		"about": "Pup missing, Sprout unlocked. Narrow Vent spawns on Floor 1.",
		"told": [&"hub_pup_missing"],
		"form": "sprout",
		"scene": "f1",
	},
	&"pup.home": {
		"after": &"pup.active",
		"about": "Pup just rescued. Homecoming talk is ready in Base.",
		"told": [&"f1_pup_freed"],
		"forget": [&"hub_pup_rescued"],
		"scrap": 30,
		"seeds": 6,
		"form": "stalker",
		"scene": "hub",
	},
	&"door.ready": {
		"after": &"pup.home",
		"about": "Pup home with 40 scrap. Clear The Spill and open the Rat Door.",
		"told": [&"hub_pup_rescued"],
		"forget": [&"hub_rat_door_opened"],
		"scrap": 40,
		"form": "stalker",
		"scene": "hub",
	},
	&"door.home": {
		"after": &"door.ready",
		"about": "The Spill cleared & Rat Door opened. Elder, Villager & Lantern Wall active.",
		"areas": [&"spill"],
		"facts": {"rat_door_open": 1},
		"forget": [&"hub_rat_door_opened"],
		"form": "stalker",
		"scene": "hub",
	},
	&"boss1.beaten": {
		"after": &"door.home",
		"about": "Harvester beaten, Tank unlocked.",
		"told": [&"hub_rat_door_opened"],
		"facts": {"runs": 4, "boss_beaten/harvester": 1},
		"scrap": 80,
		"form": "tank",
		"scene": "hub",
	},
	&"blacksmith.ready": {
		"after": &"boss1.beaten",
		"about": "Harvester beaten and Pup home. Blacksmith missing talk is ready.",
		"forget": [&"hub_blacksmith_missing", &"hub_blacksmith_rescued"],
		"form": "tank",
		"scene": "hub",
	},
	&"blacksmith.active": {
		"after": &"blacksmith.ready",
		"about": "Blast Bulkhead is on Floor 1. Smash it with Tank's charged heavy.",
		"told": [&"hub_blacksmith_missing"],
		"form": "tank",
		"scene": "f1",
	},
	&"blacksmith.home": {
		"after": &"blacksmith.active",
		"about": "Blacksmith just rescued. Homecoming talk & Base Anvil ready.",
		"told": [&"f1_blacksmith_freed"],
		"forget": [&"hub_blacksmith_rescued"],
		"scrap": 120,
		"form": "tank",
		"scene": "hub",
	},
	&"gardener.ready": {
		"after": &"blacksmith.home",
		"about": "3 Floor 2 rooms cleared. Gardener missing talk is ready.",
		"told": [&"hub_blacksmith_rescued"],
		"facts": {"runs": 5, "rooms_cleared/FL-02": 3},
		"forget": [&"hub_gardener_missing", &"hub_gardener_rescued"],
		"form": "stalker",
		"scene": "hub",
	},
	&"gardener.active": {
		"after": &"gardener.ready",
		"about": "Broken Sluice is on Floor 2. Enter as Bamboo Stalker.",
		"told": [&"hub_gardener_missing"],
		"form": "stalker",
		"scene": "f2",
	},
	&"gardener.home": {
		"after": &"gardener.active",
		"about": "Gardener just rescued. Homecoming talk & GARDEN room unlocked.",
		"told": [&"f2_gardener_freed"],
		"forget": [&"hub_gardener_rescued"],
		"seeds": 16,
		"form": "stalker",
		"scene": "hub",
	},
	&"boss2.beaten": {
		"after": &"gardener.home",
		"about": "Conduit-Centipede beaten, Briar Rose unlocked.",
		"told": [&"hub_gardener_rescued"],
		"facts": {"boss_met/conduit_centipede": 1, "boss_beaten/conduit_centipede": 1},
		"scrap": 200,
		"form": "rose",
		"scene": "hub",
	},
	&"boss3.beaten": {
		"after": &"boss2.beaten",
		"about": "Sovereign Glasshouse beaten.",
		"facts": {"boss_met/sovereign_glasshouse": 1, "boss_beaten/sovereign_glasshouse": 1},
		"scrap": 320,
		"form": "rose",
		"scene": "hub",
	},
	&"everything": {
		"after": &"boss3.beaten",
		"about": "All forms, all rescued rats, maxed weapons, rich hub purse.",
		"scrap": 600,
		"seeds": 40,
		"weapons": {"tank_strong": 3, "stalker_mid": 3, "rose_fast": 3},
		"form": "tank",
		"scene": "hub",
	},
}


static func has(point_id: StringName) -> bool:
	return POINTS.has(point_id)


static func names() -> Array[String]:
	var out: Array[String] = []
	for id: StringName in ORDER:
		out.append(String(id))
	return out


static func next_point(current: StringName) -> StringName:
	if current == &"" or not ORDER.has(current):
		return ORDER[0]
	var idx := ORDER.find(current)
	return ORDER[mini(idx + 1, ORDER.size() - 1)]


static func resolve_chain(point_id: StringName) -> Array[StringName]:
	var chain: Array[StringName] = []
	var seen := {}
	var cur := point_id
	while cur != &"":
		if seen.has(cur) or not POINTS.has(cur):
			break
		seen[cur] = true
		chain.push_front(cur)
		cur = POINTS[cur].get("after", &"")
	return chain


## Applies the full chain into the sandbox (enabling sandbox cleanly) and returns metadata
## including resolved `form` (StringName) and `scene` (place alias String).
static func apply_state(point_id: StringName, sandbox: Variant) -> Dictionary:
	if not has(point_id):
		return {"ok": false, "text": "Unknown story point '%s'." % point_id}
	var chain := resolve_chain(point_id)
	RunPowers.start_new_run()
	RunStats.clear()
	sandbox.enable(false)
	StoryState.reset()
	IntroState.replaying = false
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = true

	var final_form := PlayerForms.SPROUT
	var final_scene := "hub"
	for step_id: StringName in chain:
		var spec: Dictionary = POINTS[step_id]
		if bool(spec.get("intro_seen", false)):
			StoryState.mark_told(IntroState.SEEN)
		if bool(spec.get("intro_rescued", false)):
			StoryState.mark_told(IntroState.RESCUED)
		var facts: Dictionary = spec.get("facts", {})
		for raw_key: String in facts.keys():
			var amount := int(facts[raw_key])
			if raw_key.contains("/"):
				var parts := raw_key.split("/", false, 1)
				StoryState.set_count(StringName(parts[0]), amount, StringName(parts[1]))
			else:
				StoryState.set_count(StringName(raw_key), amount)
		var told_list: Array = spec.get("told", [])
		for beat_id: StringName in told_list:
			StoryState.mark_told(beat_id)
			var beat := StoryCatalog.find(beat_id)
			if beat != null and beat.grants_fact != &"":
				StoryState.set_count(beat.grants_fact, 1)
		var forget_list: Array = spec.get("forget", [])
		for beat_id: StringName in forget_list:
			StoryState.forget(beat_id)
		if spec.has("scrap"):
			HubGarden.scrap = int(spec["scrap"])
		if spec.has("seeds"):
			HubGarden.seeds = int(spec["seeds"])
		if spec.has("weapons"):
			var weapons: Dictionary = spec["weapons"]
			for form_key: String in weapons.keys():
				HubGarden.set_weapon_level(StringName(form_key), int(weapons[form_key]))
		if spec.has("form"):
			var alias := String(spec["form"]).to_lower()
			final_form = FORM_ALIASES.get(alias, PlayerForms.SPROUT)
		if spec.has("scene"):
			final_scene = String(spec["scene"])

	# Restore exact target scrap/seeds if weapons bumped temp scrap.
	var target_spec: Dictionary = POINTS[point_id]
	if target_spec.has("scrap"):
		HubGarden.scrap = int(target_spec["scrap"])
	if target_spec.has("seeds"):
		HubGarden.seeds = int(target_spec["seeds"])

	StoryState.save()
	HubGarden.save()
	PlayerForms.select(0, final_form)
	sandbox.set_active_point(point_id)
	return {
		"ok": true,
		"point": point_id,
		"form": final_form,
		"scene": final_scene,
		"about": String(target_spec.get("about", "")),
	}
