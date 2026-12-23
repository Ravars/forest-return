class_name RunPowers
extends RefCounted
## What each player has collected this run. Lives across scenes, and is emptied when a new run starts.

const OFFER_COUNT := 3
const LEVEL_2_CHANCE := 0.26
const LEVEL_3_CHANCE := 0.07
const HEARTWOOD_HEALTH := 20.0

## Test option: powers survive death and restarts.
static var keep_between_runs: bool = false
## Goes up with every change, so the HUD knows when to redraw.
static var revision: int = 0
## Rewards earned but not picked up yet. They follow the players into the next room.
static var unclaimed: Array[Dictionary] = []

static var _owned: Array[Dictionary] = [{}, {}] # per player: power id -> level
static var _heartwood: Array[int] = [0, 0]


static func start_new_run() -> void:
	unclaimed.clear()
	if not keep_between_runs:
		clear_all()


static func clear_all() -> void:
	_owned = [{}, {}]
	_heartwood = [0, 0]
	revision += 1


static func level_of(player_index: int, id: StringName) -> int:
	return int(_owned[player_index].get(id, 0))


## Level 0 removes the power.
static func set_level(player_index: int, id: StringName, level: int) -> void:
	var power := PowerCatalog.find(id)
	if power == null:
		push_warning("RunPowers: unknown power '%s'" % id)
		return
	level = clampi(level, 0, power.max_level())
	if level == 0:
		_owned[player_index].erase(id)
	else:
		_owned[player_index][id] = level
	revision += 1


## In the order they were picked: [{"power": PowerData, "level": int}].
static func get_owned(player_index: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id: StringName in _owned[player_index]:
		list.append({"power": PowerCatalog.find(id), "level": _owned[player_index][id]})
	return list


static func bonus_health(player_index: int) -> float:
	return _heartwood[player_index] * HEARTWOOD_HEALTH


static func add_heartwood(player_index: int) -> void:
	_heartwood[player_index] += 1
	revision += 1


static func owns_family(player_index: int, family: String) -> bool:
	for id: StringName in _owned[player_index]:
		var power := PowerCatalog.find(id)
		if not power.is_combined() and power.family == family:
			return true
	return false


static func can_offer(player_index: int, power: PowerData, form_id: StringName) -> bool:
	if level_of(player_index, power.id) >= power.max_level():
		return false
	if power.is_combined() and not (owns_family(player_index, power.family) and owns_family(player_index, power.second_family)):
		return false
	if power.needs_any.is_empty() or form_id in power.forms_without_needs:
		return true
	return power.needs_any.any(func(id: StringName) -> bool: return level_of(player_index, id) > 0)


## Up to three choices as [{"power", "level"}]. The first two come from `family` when it still has some.
static func roll_offers(player_index: int, form_id: StringName, family: StringName = &"", min_level: int = 1) -> Array[Dictionary]:
	var favoured: Array[PowerData] = []
	var others: Array[PowerData] = []
	for power in PowerCatalog.all():
		if not can_offer(player_index, power, form_id):
			continue
		if family != &"" and (power.family == String(family) or power.second_family == String(family)):
			favoured.append(power)
		else:
			others.append(power)
	favoured.shuffle()
	others.shuffle()
	var picked: Array[PowerData] = []
	picked.append_array(favoured.slice(0, 2))
	for power: PowerData in others + favoured.slice(2):
		if picked.size() < OFFER_COUNT:
			picked.append(power)
	var offers: Array[Dictionary] = []
	for power in picked:
		offers.append({"power": power, "level": _roll_level(player_index, power, min_level)})
	return offers


## Choices of the "Growth" reward: powers already owned, one level higher.
static func roll_upgrades(player_index: int) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	for entry in get_owned(player_index):
		var power: PowerData = entry["power"]
		if entry["level"] < power.max_level():
			offers.append({"power": power, "level": entry["level"] + 1})
	offers.shuffle()
	return offers.slice(0, OFFER_COUNT)


static func _roll_level(player_index: int, power: PowerData, min_level: int) -> int:
	var owned := level_of(player_index, power.id)
	if owned > 0:
		return owned + 1
	var roll := randf()
	var level := 3 if roll < LEVEL_3_CHANCE else (2 if roll < LEVEL_3_CHANCE + LEVEL_2_CHANCE else 1)
	return clampi(level, min_level, power.max_level()) if min_level <= power.max_level() else power.max_level()
