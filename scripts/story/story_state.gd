class_name StoryState
extends RefCounted
## What the story remembers between runs, kept in user://story.cfg: how often things happened, and which
## beats were told. StoryDirector writes it; beats read it through their conditions.
##
## A fact is counted twice, in total and for whoever it was about:
##   StoryState.record(StoryState.DEATHS, &"harvester")
##   StoryState.count(StoryState.DEATHS)                 every death
##   StoryState.count(StoryState.DEATHS, &"harvester")   only those to the Harvester
## Any other name works too: StoryState.record(&"met_the_shaman")

const RUNS := &"runs"
const DEATHS := &"deaths" ## About the killer.
const KILLS := &"kills" ## About the enemy. Bosses count as BOSS_BEATEN instead.
const BOSS_MET := &"boss_met"
const BOSS_BEATEN := &"boss_beaten"
const ROOMS_CLEARED := &"rooms_cleared" ## About the floor, such as "FL-01".
const HIDEOUTS := &"hideouts" ## About the floor.
const CLUE_PLANTS_INSIDE := &"clue_plants_inside" ## Seen in the Sorting Annex: the machines have plants in them.
const RAT_PUP_QUEST_ACTIVE := &"rat_pup_quest_active"
const RAT_PUP_RESCUED := &"rat_pup_rescued"
const RAT_DOOR_OPEN := &"rat_door_open"
const RAT_BLACKSMITH_QUEST_ACTIVE := &"rat_blacksmith_quest_active"
const RAT_BLACKSMITH_RESCUED := &"rat_blacksmith_rescued"
const RAT_GARDENER_QUEST_ACTIVE := &"rat_gardener_quest_active"
const RAT_GARDENER_RESCUED := &"rat_gardener_rescued"
const RAT_TRADER_HOME := &"rat_trader_home"
const RAT_TINKER_RESCUED := &"rat_tinker_rescued"
const RAT_SHAMAN_RESCUED := &"rat_shaman_rescued"
const RAT_SENTINEL_RESCUED := &"rat_sentinel_rescued"
const DEFAULT_PATH := "user://story.cfg"

## Tests point this elsewhere, so they never touch the real story.
static var path := DEFAULT_PATH
## Who ended the last run. Empty when nobody did.
static var last_killer: StringName = &""

static var _ever: Dictionary = {} # "deaths" or "deaths/harvester" -> how often
static var _this_run: Dictionary = {} # The same, since the last run started.
static var _told: Dictionary = {} # beat id -> how often
static var _loaded: bool = false


## False in tests and tools started with `godot -s`: they neither show beats nor save, unless they set `path`.
static func is_on() -> bool:
	return SafeConfig.is_persistent(path, DEFAULT_PATH)


static func record(fact: StringName, about: StringName = &"") -> void:
	load_once()
	for counts: Dictionary in [_ever, _this_run]:
		counts[String(fact)] = int(counts.get(String(fact), 0)) + 1
		if about != &"":
			var key := _key(fact, about)
			counts[key] = int(counts.get(key, 0)) + 1


static func count(fact: StringName, about: StringName = &"", this_run: bool = false) -> int:
	load_once()
	return int((_this_run if this_run else _ever).get(_key(fact, about), 0))


## Sets a fact's count directly (for dev tools and tests). When `about` is set, updates that specific key
## and ensures the total fact count is at least `amount`.
static func set_count(fact: StringName, amount: int, about: StringName = &"", this_run_only: bool = false) -> void:
	load_once()
	var clamped := maxi(amount, 0)
	var targets: Array = [_this_run] if this_run_only else [_ever, _this_run]
	for counts: Dictionary in targets:
		var key := _key(fact, about)
		if clamped == 0:
			counts.erase(key)
		else:
			counts[key] = clamped
		if about != &"" and int(counts.get(String(fact), 0)) < clamped:
			counts[String(fact)] = clamped
	save()


static func was_told(beat_id: StringName) -> bool:
	return times_told(beat_id) > 0


static func times_told(beat_id: StringName) -> int:
	load_once()
	return int(_told.get(String(beat_id), 0))


static func mark_told(beat_id: StringName) -> void:
	_told[String(beat_id)] = times_told(beat_id) + 1
	save()


## Makes a beat new again.
static func forget(beat_id: StringName) -> void:
	load_once()
	_told.erase(String(beat_id))
	save()


static func begin_run() -> void:
	load_once()
	_this_run.clear()
	last_killer = &""
	record(RUNS)
	save()


## All counts, for the story panel.
static func get_facts() -> Dictionary:
	load_once()
	return _ever.duplicate()


## Back to a new game, hub included.
static func reset() -> void:
	HubGarden.reset()
	_loaded = true
	_clear()
	save()


static func load_once() -> void:
	if not _loaded:
		load_save()


## Not called reload(): that is a function every Script has.
static func load_save() -> void:
	_loaded = true
	_clear()
	if not is_on():
		return
	var file := SafeConfig.load_or_quarantine(path, "StoryState")
	if file == null:
		return
	_ever = file.get_value("story", "ever", {})
	_this_run = file.get_value("story", "this_run", {})
	_told = file.get_value("story", "told", {})
	last_killer = file.get_value("story", "last_killer", &"")


static func save() -> void:
	if not is_on():
		return
	load_once()
	var file := ConfigFile.new()
	file.set_value("story", "ever", _ever)
	file.set_value("story", "this_run", _this_run)
	file.set_value("story", "told", _told)
	file.set_value("story", "last_killer", last_killer)
	SafeConfig.save_atomic(file, path, "StoryState")


static func _clear() -> void:
	_ever = {}
	_this_run = {}
	_told = {}
	last_killer = &""


static func _key(fact: StringName, about: StringName) -> String:
	return String(fact) if about == &"" else "%s/%s" % [fact, about]
