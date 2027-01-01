class_name HubGarden
extends RefCounted
## What the hub remembers between runs, kept in user://garden.cfg: the scrap and seeds brought home, which areas are
## free of trash, and what was planted. HubLife shows it.

const DEFAULT_PATH := "user://garden.cfg"
## Runs a tree needs to reach its Young and its Grown shape.
const YOUNG_AGE := 1
const GROWN_AGE := 3
## What rare_age() says before a rare tree is planted.
const RARE_UNKNOWN := -2
const RARE_SEED := -1
const AREAS := 6
const BEDS := 25
const WEAPON_MAX_LEVEL := 3
const WEAPON_PRICES: Array[int] = [60, 120, 200]
const WEAPON_DAMAGE_PER_LEVEL := 0.06
const WEAPON_NEEDS_BOSS: Array[StringName] = [&"", &"harvester", &"conduit_centipede"]

## Tests point this elsewhere, so they never touch the real garden.
static var path := DEFAULT_PATH
static var scrap: int = 0
static var seeds: int = 0

static var _cleared: Dictionary = {} # area id -> true
static var _trees: Dictionary = {} # bed id -> how many runs old
static var _weapons: Dictionary = {} # form id -> weapon level (0..3)
static var _kinds: Dictionary = {} # bed id -> HubBed.Kind, noted by the beds so that a run knows too
static var _rare: Dictionary = {} # Grove id -> how many runs old, or RARE_SEED
static var _rings: Dictionary = {} # TreeRings id -> [the side each player wears]
static var _fruit: Array = ["", ""] # the Grove id of the fruit each player carries, or empty
static var _valves: Dictionary = {} # RunPressure id -> how far it is open
static var _pressure: Dictionary = {} # form id -> the most pressure it has won with
static var _roots: Dictionary = {} # form id -> [the WeaponRoots id each player picked, or empty]
static var _feats: Dictionary = {} # WeaponRoots id -> how much of its feat is done
static var _was_away: bool = false # A run was started since the last visit.
static var _loaded: bool = false


## False in tests and tools started with `godot -s`: the garden works, but is not saved, unless they set `path`.
static func is_saved() -> bool:
	return SafeConfig.is_persistent(path, DEFAULT_PATH)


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
	_grow_rare(1)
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


static func note_kind(bed: StringName, kind: int) -> void:
	load_once()
	_kinds[String(bed)] = kind


## Grown trees of one HubBed.Kind.
static func grown_count(kind: int) -> int:
	load_once()
	var count := 0
	for bed: String in _trees:
		if int(_trees[bed]) >= GROWN_AGE and int(_kinds.get(bed, -1)) == kind:
			count += 1
	return count


static func rare_age(tree: StringName) -> int:
	load_once()
	return int(_rare.get(String(tree), RARE_UNKNOWN))


static func has_rare_tree(tree: StringName) -> bool:
	return rare_age(tree) >= 0


## Goes home at once, so falling later in the run does not lose it. False when it was found before.
static func find_rare_seed(tree: StringName) -> bool:
	if rare_age(tree) != RARE_UNKNOWN:
		return false
	_rare[String(tree)] = RARE_SEED
	save()
	return true


static func plant_rare(tree: StringName) -> bool:
	if rare_age(tree) != RARE_SEED:
		return false
	_rare[String(tree)] = 0
	StoryState.record(&"rare_tree_planted", tree)
	save()
	StoryState.save()
	return true


## For the console and tests: RARE_UNKNOWN takes it away.
static func set_rare(tree: StringName, age: int) -> void:
	load_once()
	if age == RARE_UNKNOWN:
		_rare.erase(String(tree))
	else:
		_rare[String(tree)] = age
	save()


static func fruit(player_index: int) -> StringName:
	load_once()
	return StringName(_fruit[player_index])


static func set_fruit(player_index: int, tree: StringName) -> void:
	load_once()
	_fruit[player_index] = String(tree)
	save()


static func _grow_rare(runs: int) -> void:
	for tree: String in _rare:
		if int(_rare[tree]) >= 0:
			_rare[tree] = int(_rare[tree]) + runs


static func area_count() -> int:
	load_once()
	return _cleared.size()


static func weapon_level(form_id: StringName) -> int:
	load_once()
	if form_id == &"":
		return 0
	return clampi(int(_weapons.get(String(form_id), 0)), 0, WEAPON_MAX_LEVEL)


static func weapon_damage_bonus(form_id: StringName) -> float:
	return float(weapon_level(form_id)) * WEAPON_DAMAGE_PER_LEVEL


static func weapon_next_price(form_id: StringName) -> int:
	var lvl := weapon_level(form_id)
	if lvl >= WEAPON_MAX_LEVEL or not form_id in PlayerForms.ORDER:
		return -1
	return WEAPON_PRICES[lvl]


## Boss id still needed before `form_id`'s weapon can reach its next level, or empty.
static func weapon_missing_boss(form_id: StringName) -> StringName:
	var lvl := weapon_level(form_id)
	if lvl >= WEAPON_MAX_LEVEL or not form_id in PlayerForms.ORDER:
		return &""
	var boss := WEAPON_NEEDS_BOSS[lvl]
	if boss != &"" and StoryState.count(StoryState.BOSS_BEATEN, boss) == 0:
		return boss
	return &""


static func can_upgrade_weapon(form_id: StringName) -> bool:
	var price := weapon_next_price(form_id)
	if price < 0 or weapon_missing_boss(form_id) != &"":
		return false
	return scrap >= price


## Spends home scrap and raises `form_id`'s weapon by one level in a single atomic save.
static func upgrade_weapon(form_id: StringName) -> bool:
	load_once()
	if not can_upgrade_weapon(form_id):
		return false
	var lvl := weapon_level(form_id)
	scrap -= WEAPON_PRICES[lvl]
	_weapons[String(form_id)] = lvl + 1
	save()
	return true


## Directly sets `form_id`'s weapon level (0..3), for dev tools and tests.
static func set_weapon_level(form_id: StringName, level: int) -> void:
	load_once()
	var clamped := clampi(level, 0, WEAPON_MAX_LEVEL)
	if clamped == 0:
		_weapons.erase(String(form_id))
	else:
		_weapons[String(form_id)] = clamped
	save()


## The side of a ring this player wears, or -1 while the ring has not grown.
static func ring_side(ring: StringName, player_index: int) -> int:
	load_once()
	var sides: Array = _rings.get(String(ring), [])
	return int(sides[player_index]) if player_index < sides.size() else -1


## Both players start on the side it was grown for.
static func grow_ring(ring: StringName, price: int, side: int) -> bool:
	if ring_side(ring, 0) >= 0 or seeds < price:
		return false
	seeds -= price
	_rings[String(ring)] = [side, side]
	save()
	return true


static func turn_ring(ring: StringName, player_index: int, side: int) -> void:
	if ring_side(ring, player_index) in [-1, side]:
		return
	_rings[String(ring)][player_index] = side
	save()


## For the console and tests. Side -1 takes the ring away.
static func set_ring(ring: StringName, side: int) -> void:
	load_once()
	if side < 0:
		_rings.erase(String(ring))
	else:
		_rings[String(ring)] = [side, side]
	save()


static func valve_level(valve: StringName) -> int:
	load_once()
	return int(_valves.get(String(valve), 0))


static func set_valve(valve: StringName, level: int) -> void:
	load_once()
	_valves[String(valve)] = level
	save()


static func best_pressure(form: StringName) -> int:
	load_once()
	return int(_pressure.get(String(form), 0))


static func set_best_pressure(form: StringName, pressure: int) -> void:
	load_once()
	_pressure[String(form)] = pressure
	save()


static func weapon_root(form: StringName, player_index: int) -> StringName:
	load_once()
	var picks: Array = _roots.get(String(form), [])
	return StringName(picks[player_index]) if player_index < picks.size() else &""


static func set_weapon_root(form: StringName, player_index: int, root: StringName) -> void:
	load_once()
	if not _roots.has(String(form)):
		_roots[String(form)] = ["", ""]
	_roots[String(form)][player_index] = String(root)
	save()


static func feat(root: StringName) -> int:
	load_once()
	return int(_feats.get(String(root), 0))


static func set_feat(root: StringName, amount: int) -> void:
	load_once()
	_feats[String(root)] = amount
	save()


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
	_grow_rare(runs)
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
	if not is_saved():
		return
	var file := SafeConfig.load_or_quarantine(path, "HubGarden")
	if file == null:
		return
	scrap = file.get_value("garden", "scrap", 0)
	seeds = file.get_value("garden", "seeds", 0)
	_cleared = file.get_value("garden", "cleared", {})
	_trees = file.get_value("garden", "trees", {})
	_weapons = file.get_value("garden", "weapons", {})
	_kinds = file.get_value("garden", "kinds", {})
	_rare = file.get_value("garden", "rare", {})
	_rings = file.get_value("garden", "rings", {})
	_fruit = file.get_value("garden", "fruit", ["", ""])
	_valves = file.get_value("garden", "valves", {})
	_pressure = file.get_value("garden", "pressure", {})
	_roots = file.get_value("garden", "roots", {})
	_feats = file.get_value("garden", "feats", {})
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
	file.set_value("garden", "weapons", _weapons)
	file.set_value("garden", "kinds", _kinds)
	file.set_value("garden", "rare", _rare)
	file.set_value("garden", "rings", _rings)
	file.set_value("garden", "fruit", _fruit)
	file.set_value("garden", "valves", _valves)
	file.set_value("garden", "pressure", _pressure)
	file.set_value("garden", "roots", _roots)
	file.set_value("garden", "feats", _feats)
	file.set_value("garden", "was_away", _was_away)
	SafeConfig.save_atomic(file, path, "HubGarden")


static func _clear() -> void:
	scrap = 0
	seeds = 0
	_cleared = {}
	_trees = {}
	_weapons = {}
	_kinds = {}
	_rare = {}
	_rings = {}
	_fruit = ["", ""]
	_valves = {}
	_pressure = {}
	_roots = {}
	_feats = {}
	_was_away = false
