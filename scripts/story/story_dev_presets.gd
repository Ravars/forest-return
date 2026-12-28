class_name StoryDevPresets
extends RefCounted
## Dev-tool helpers for the F3 StoryPanel: stages any StoryBeat's exact requirements
## and provides 1-click Mission Presets for testing Rat Rescue quests.

const PRESETS: Array[Dictionary] = [
	{"id": &"pup_ready", "label": "Pup: Ready"},
	{"id": &"pup_active", "label": "Pup: Active"},
	{"id": &"blacksmith_ready", "label": "Smith: Ready"},
	{"id": &"blacksmith_active", "label": "Smith: Active"},
	{"id": &"gardener_ready", "label": "Gardener: Ready"},
	{"id": &"gardener_active", "label": "Gardener: Active"},
	{"id": &"all_rescued", "label": "All Rescued"},
]


## Mutates StoryState so `beat` has every condition, `after`, and `unless_told` requirement met
## and is ready to fire on its next matching Moment.
static func stage_beat(beat: StoryBeat) -> void:
	if beat == null:
		return
	IntroState.finish()
	IntroState.finish_rescue()
	for other: StringName in beat.after:
		StoryState.mark_told(other)
	for other: StringName in beat.unless_told:
		StoryState.forget(other)
	for cond: StoryCondition in beat.conditions:
		if cond == null:
			continue
		var fact := StringName(cond.fact)
		var about := StringName(cond.about)
		var now := StoryState.count(fact, about, cond.this_run)
		match cond.test:
			StoryCondition.Test.AT_LEAST:
				if now < cond.amount:
					StoryState.set_count(fact, cond.amount, about, cond.this_run)
			StoryCondition.Test.EXACTLY:
				StoryState.set_count(fact, cond.amount, about, cond.this_run)
			StoryCondition.Test.EVERY:
				StoryState.set_count(fact, maxi(cond.amount, 1), about, cond.this_run)
			StoryCondition.Test.AT_MOST:
				if now > cond.amount:
					StoryState.set_count(fact, cond.amount, about, cond.this_run)
	StoryState.forget(beat.id)
	StoryState.save()


## Applies a named mission preset from a clean post-intro baseline so the target mission
## is immediately ready to trigger (or already active in-floor).
static func apply_preset(preset_id: StringName) -> void:
	StoryState.reset()
	IntroState.finish()
	IntroState.finish_rescue()
	match preset_id:
		&"pup_ready":
			StoryState.set_count(StoryState.RUNS, 2)
			StoryState.forget(&"hub_pup_missing")
			StoryState.forget(&"hub_pup_rescued")
		&"pup_active":
			StoryState.set_count(StoryState.RUNS, 2)
			StoryState.mark_told(&"hub_pup_missing")
			StoryState.set_count(StoryState.RAT_PUP_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_PUP_RESCUED, 0)
		&"blacksmith_ready":
			StoryState.set_count(StoryState.RUNS, 4)
			StoryState.set_count(StoryState.BOSS_MET, 1, &"harvester")
			StoryState.set_count(StoryState.BOSS_BEATEN, 1, &"harvester")
			StoryState.set_count(StoryState.RAT_PUP_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_PUP_RESCUED, 1)
			StoryState.set_count(StoryState.RAT_DOOR_OPEN, 1)
			StoryState.mark_told(&"hub_pup_missing")
			StoryState.mark_told(&"f1_pup_freed")
			StoryState.mark_told(&"hub_pup_rescued")
			StoryState.mark_told(&"hub_rat_door_opened")
			StoryState.forget(&"hub_blacksmith_missing")
			StoryState.forget(&"hub_blacksmith_rescued")
		&"blacksmith_active":
			apply_preset(&"blacksmith_ready")
			StoryState.mark_told(&"hub_blacksmith_missing")
			StoryState.set_count(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_BLACKSMITH_RESCUED, 0)
		&"gardener_ready":
			StoryState.set_count(StoryState.RUNS, 5)
			StoryState.set_count(StoryState.BOSS_BEATEN, 1, &"harvester")
			StoryState.set_count(StoryState.ROOMS_CLEARED, 3, &"FL-02")
			StoryState.set_count(StoryState.RAT_PUP_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_PUP_RESCUED, 1)
			StoryState.set_count(StoryState.RAT_DOOR_OPEN, 1)
			StoryState.set_count(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_BLACKSMITH_RESCUED, 1)
			StoryState.mark_told(&"hub_pup_missing")
			StoryState.mark_told(&"hub_pup_rescued")
			StoryState.mark_told(&"hub_rat_door_opened")
			StoryState.mark_told(&"hub_blacksmith_missing")
			StoryState.mark_told(&"hub_blacksmith_rescued")
			StoryState.forget(&"hub_gardener_missing")
			StoryState.forget(&"hub_gardener_rescued")
		&"gardener_active":
			apply_preset(&"gardener_ready")
			StoryState.mark_told(&"hub_gardener_missing")
			StoryState.set_count(StoryState.RAT_GARDENER_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_GARDENER_RESCUED, 0)
		&"all_rescued":
			StoryState.set_count(StoryState.RUNS, 6)
			StoryState.set_count(StoryState.BOSS_MET, 1, &"harvester")
			StoryState.set_count(StoryState.BOSS_BEATEN, 1, &"harvester")
			StoryState.set_count(StoryState.BOSS_MET, 1, &"conduit_centipede")
			StoryState.set_count(StoryState.BOSS_BEATEN, 1, &"conduit_centipede")
			StoryState.set_count(StoryState.ROOMS_CLEARED, 3, &"FL-02")
			StoryState.set_count(StoryState.RAT_PUP_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_PUP_RESCUED, 1)
			StoryState.set_count(StoryState.RAT_DOOR_OPEN, 1)
			StoryState.set_count(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_BLACKSMITH_RESCUED, 1)
			StoryState.set_count(StoryState.RAT_GARDENER_QUEST_ACTIVE, 1)
			StoryState.set_count(StoryState.RAT_GARDENER_RESCUED, 1)
			for beat_id: StringName in [
				&"hub_pup_missing", &"f1_pup_freed", &"hub_pup_rescued",
				&"hub_rat_door_opened",
				&"hub_blacksmith_missing", &"f1_blacksmith_freed", &"hub_blacksmith_rescued",
				&"hub_gardener_missing", &"f2_gardener_freed", &"hub_gardener_rescued",
			]:
				StoryState.mark_told(beat_id)
	StoryState.save()
