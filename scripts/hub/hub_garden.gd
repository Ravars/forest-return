class_name HubGarden
extends RefCounted
## What the hub remembers between runs, kept in user://garden.cfg: the scrap and seeds brought home, which areas are
## free of trash, and what was planted. HubLife shows it.

const DEFAULT_PATH := "user://garden.cfg"
## Runs a tree needs to reach its Young and its Grown shape.
const YOUNG_AGE := 1
const GROWN_AGE := 3
const AREAS := 6
const BEDS := 25

## Tests point this elsewhere, so they never touch the real garden.
static var path := DEFAULT_PATH
static var scrap: int = 0
static var seeds: int = 0

static var _cleared: Dictionary = {} # area id -> true
static var _trees: Dictionary = {} # bed id -> how many runs old
static var _was_away: bool = false # A run was started since the last visit.
static var _loaded: bool = false


## False in tests and tools started with `godot -s`: the garden works, but is not saved, unless they set `path`.
static func is_saved() -> bool:
	return path != DEFAULT_PATH or Engine.get_main_loop().get_script() == null


## What a run did not spend goes home, however the run ended.
static func bring_home() -> void:
	load_once()
	if RunPowers.scrap == 0 and RunPowers.seeds == 0:
		return
	scrap += RunPowers.scrap
	seeds += RunPowers.seeds
	RunPowers.scrap = 0
	RunPowers.seeds = 0
	save()


## Before the notes of a run are wiped. A run in which nothing happened does not make the trees older.
static func end_run() -> void:
	bring_home()
	if not _was_away and (RunStats.kills > 0 or RunStats.rooms > 0):
		_was_away = true
		save()


## Call on arriving in the hub. True when a run has passed, which makes every tree a run older.
static func come_back() -> bool:
	end_run()
	if not _was_away:
		return false
	_was_away = false
	RunStats.clear()
	for bed: String in _trees:
		_trees[bed] = int(_trees[bed]) + 1
	save()
	return true


static func is_cleared(area: StringName) -> bool:
	load_once()
	return _cleared.has(String(area))


## False when there is not enough scrap at home.
static func clear_area(area: StringName, price: int) -> bool:
	if is_cleared(area) or scrap < price:
		return false
	scrap -= price
	_cleared[String(area)] = true
	StoryState.record(&"area_cleared", area)
	save()
	StoryState.save()
	return true


static func is_planted(bed: StringName) -> bool:
	load_once()
	return _trees.has(String(bed))


static func age_of(bed: StringName) -> int:
	load_once()
	return int(_trees.get(String(bed), -1))


static func plant(bed: StringName, price: int) -> bool:
	if is_planted(bed) or seeds < price:
		return false
	seeds -= price
	_trees[String(bed)] = 0
	StoryState.record(&"tree_planted")
	save()
	StoryState.save()
	return true


static func tree_count() -> int:
	load_once()
	return _trees.size()


static func area_count() -> int:
	load_once()
	return _cleared.size()


## How alive the hub is, from 0 to 1. Trees count for more as they grow.
static func life() -> float:
	load_once()
	var grown := 0.0
	for bed: String in _trees:
		grown += 0.4 + 0.6 * clampf(float(_trees[bed]) / GROWN_AGE, 0.0, 1.0)
	return clampf(0.3 * _cleared.size() / AREAS + 0.7 * grown / BEDS, 0.0, 1.0)


## For the test panel.
static func grow_all(runs: int = 1) -> void:
	load_once()
	for bed: String in _trees:
		_trees[bed] = int(_trees[bed]) + runs
	save()


## Back to the derelict hub of a new game.
static func reset() -> void:
	_loaded = true
	_clear()
	save()


static func load_once() -> void:
	if not _loaded:
		load_save()


static func load_save() -> void:
	_loaded = true
	_clear()
	if not is_saved() or not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK:
		push_warning("HubGarden: %s cannot be read. It was kept as .broken and the garden starts over." % path)
		DirAccess.rename_absolute(path, path + ".broken")
		return
	scrap = file.get_value("garden", "scrap", 0)
	seeds = file.get_value("garden", "seeds", 0)
	_cleared = file.get_value("garden", "cleared", {})
	_trees = file.get_value("garden", "trees", {})
	_was_away = file.get_value("garden", "was_away", false)


static func save() -> void:
	if not is_saved():
		return
	load_once()
	var file := ConfigFile.new()
	file.set_value("garden", "scrap", scrap)
	file.set_value("garden", "seeds", seeds)
	file.set_value("garden", "cleared", _cleared)
	file.set_value("garden", "trees", _trees)
	file.set_value("garden", "was_away", _was_away)
	# Written beside it first, so a crash halfway never costs the garden.
	var error := file.save(path + ".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(path + ".tmp", path)
	if error != OK:
		push_warning("HubGarden: could not save %s (%s)" % [path, error_string(error)])


static func _clear() -> void:
	scrap = 0
	seeds = 0
	_cleared = {}
	_trees = {}
	_was_away = false
