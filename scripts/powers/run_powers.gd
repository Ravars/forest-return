class_name RunPowers
extends RefCounted
## What each player has collected this run. Lives across scenes, and is emptied when a new run starts.

const OFFER_COUNT := 3
const LEVEL_2_CHANCE := 0.26
const LEVEL_3_CHANCE := 0.07
const HEARTWOOD_HEALTH := 20.0

## Test option: powers survive death and restarts.
static var keep_between_runs: bool = false
## How often each player has used Second Look this run.
static var looks_used: Array[int] = [0, 0]
## Goes up with every change, so the HUD knows when to redraw.
static var revision: int = 0
## Rewards earned but not picked up yet. They follow the players into the next room.
static var unclaimed: Array[Dictionary] = []

## Graft rewards opened up so far; see graft_is_due().
static var grafts_found: int = 0

static var _owned: Array[Dictionary] = [{}, {}] # per player: power id -> level
static var _bonus_health: Array[float] = [0.0, 0.0]
static var _carried_health: Array[float] = [-1.0, -1.0] # per player HP carried across mid-run scene transitions (-1 = full)
static var _charms: Array[Dictionary] = [{}, {}] # per player: RunCharms id -> how many

## Money of this run. Players share it.
static var scrap: int = 0
## Freed from the robots' plant experiments. Shared too; the rat elder plants them.
static var seeds: int = 0


## What is left of the last run goes home to the Mother Tree first.
static func start_new_run() -> void:
	HubGarden.end_run()
	unclaimed.clear()
	scrap = 0
	seeds = 0
	grafts_found = 0
	looks_used = [0, 0]
	RunStats.clear()
	PackPacing.reset()
	ClingingBurrs.reset_hints()
	_carried_health = [-1.0, -1.0]
	if not keep_between_runs:
		clear_all()
	RunRust.clear()
	CollectorHunt.came_this_run = false


static func clear_all() -> void:
	_owned = [{}, {}]
	_bonus_health = [0.0, 0.0]
	_carried_health = [-1.0, -1.0]
	_charms = [{}, {}]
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
	return _bonus_health[player_index] + lasting_health(player_index)


## What comes from a graft, a ring or the trees at home, apart from what was won in the run.
static func lasting_health(player_index: int) -> float:
	return graft_health(player_index) + TreeRings.health(player_index) + Grove.health()


## Third Petal is paid for with health.
static func graft_health(player_index: int) -> float:
	return -PowerCatalog.find(&"third_petal").value_at(1) if level_of(player_index, &"third_petal") > 0 else 0.0


## One graft waits from the third room of Floor 1, a second one from Floor 3.
static func graft_is_due(floor_code: String, next_room: int) -> bool:
	var floor_number := maxi(floor_code.trim_prefix("FL-").to_int(), 1)
	var due := 2 if floor_number >= 3 else (1 if floor_number > 1 or next_room >= 3 else 0)
	return grafts_found < due


static func roll_grafts(player_index: int, form_id: StringName) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	for graft in PowerCatalog.all_grafts():
		if graft.form == form_id and level_of(player_index, graft.id) == 0:
			offers.append({"power": graft, "level": 1})
	offers.shuffle()
	return offers.slice(0, OFFER_COUNT)


static func add_heartwood(player_index: int) -> void:
	add_bonus_health(player_index, HEARTWOOD_HEALTH)


## Can be negative: some rats take health as payment.
static func add_bonus_health(player_index: int, amount: float) -> void:
	_bonus_health[player_index] += amount
	revision += 1


static func save_carried_health(player_index: int, hp: float) -> void:
	if player_index < 0 or player_index >= _carried_health.size():
		return
	_carried_health[player_index] = maxf(hp, 1.0)


## Consumes and returns the carried HP for this player slot (-1.0 if none was saved).
static func take_carried_health(player_index: int) -> float:
	if player_index < 0 or player_index >= _carried_health.size():
		return -1.0
	var hp := _carried_health[player_index]
	_carried_health[player_index] = -1.0
	return hp


## Snapshots every active player's current HP right before a mid-run scene change (e.g. floor -> boss).
static func snapshot_players_health(tree: SceneTree) -> void:
	if tree == null:
		return
	for node in tree.get_nodes_in_group(&"player"):
		var p := node as PlayerBase
		if p == null or p.health == null:
			continue
		var hp := p.health.max_health * 0.5 if p.health.is_dead else p.health.current_health
		save_carried_health(p.player_index, clampf(hp, 1.0, p.health.max_health))


static func charm_count(player_index: int, id: StringName) -> int:
	return int(_charms[player_index].get(id, 0))


static func add_charm(player_index: int, id: StringName, amount: int = 1) -> void:
	var count := maxi(charm_count(player_index, id) + amount, 0)
	if count == 0:
		_charms[player_index].erase(id)
	else:
		_charms[player_index][id] = count
	revision += 1


## Everything the charm adds up to, for example 0.2 for two whetstones.
static func charm_bonus(player_index: int, id: StringName) -> float:
	return charm_count(player_index, id) * float(RunCharms.INFO[id]["value"])


## Money found in the rooms; magnet rings of either player raise it. Returns what was really added.
static func find_scrap(amount: int) -> int:
	var found := roundi(amount * (1.0 + charm_bonus(0, RunCharms.MAGNET) + charm_bonus(1, RunCharms.MAGNET) + RunPressure.scrap_bonus()))
	scrap += found
	RunStats.scrap_found += found
	return found


static func find_seeds(amount: int) -> void:
	seeds += amount
	RunStats.seeds_found += amount


static func spend_scrap(amount: int) -> bool:
	if amount > scrap:
		return false
	scrap -= amount
	return true


static func owns_family(player_index: int, family: String) -> bool:
	for id: StringName in _owned[player_index]:
		var power := PowerCatalog.find(id)
		if not power.is_combined() and not power.is_graft() and power.family == family:
			return true
	return false


static func can_offer(player_index: int, power: PowerData, form_id: StringName) -> bool:
	if level_of(player_index, power.id) >= power.max_level():
		return false
	if power.needs_tree != &"" and not HubGarden.has_rare_tree(power.needs_tree):
		return false
	return _has_what_it_needs(player_index, power, form_id)


static func _has_what_it_needs(player_index: int, power: PowerData, form_id: StringName) -> bool:
	if power.is_combined() and not (owns_family(player_index, power.family) and owns_family(player_index, power.second_family)):
		return false
	if power.needs_any.is_empty() or form_id in power.forms_without_needs:
		return true
	return power.needs_any.any(func(id: StringName) -> bool: return level_of(player_index, id) > 0)


## Powers that can be given away without leaving another one useless.
static func get_loose(player_index: int, form_id: StringName) -> Array[Dictionary]:
	var loose: Array[Dictionary] = []
	for entry in get_owned(player_index):
		if (entry["power"] as PowerData).is_graft():
			continue
		var works := func() -> bool:
			return get_owned(player_index).all(func(other: Dictionary) -> bool:
				return _has_what_it_needs(player_index, other["power"], form_id))
		if _without(player_index, (entry["power"] as PowerData).id, works):
			loose.append(entry)
	return loose


## Powers not owned yet that `id` could be swapped for at the same level.
static func get_swaps(player_index: int, id: StringName, form_id: StringName) -> Array[PowerData]:
	var level := level_of(player_index, id)
	var swaps: Array[PowerData] = []
	swaps.assign(_without(player_index, id, func() -> Array:
		return PowerCatalog.all().filter(func(power: PowerData) -> bool:
			return power.id != id and level_of(player_index, power.id) == 0 and power.max_level() >= level \
				and can_offer(player_index, power, form_id))))
	return swaps


## Asks a question as if the player did not own `id`.
static func _without(player_index: int, id: StringName, question: Callable) -> Variant:
	var before := _owned[player_index]
	_owned[player_index] = before.duplicate()
	_owned[player_index].erase(id)
	var answer: Variant = question.call()
	_owned[player_index] = before
	return answer


## Powers in `seen` only come back when there is nothing else left.
## Up to three choices as [{"power", "level"}]. The first two come from `family` when it still has some.
static func roll_offers(player_index: int, form_id: StringName, family: StringName = &"", min_level: int = 1, seen: Array[PowerData] = []) -> Array[Dictionary]:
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
	var was_seen := func(power: PowerData) -> bool: return power in seen
	var fresh := favoured.filter(func(power: PowerData) -> bool: return not power in seen)
	var picked: Array[PowerData] = []
	picked.append_array(fresh.slice(0, 2))
	var rest: Array[PowerData] = []
	rest.append_array(others)
	rest.append_array(fresh.slice(2))
	# Seen ones go to the back of the queue.
	for power: PowerData in rest.filter(func(p: PowerData) -> bool: return not p in seen) + favoured.filter(was_seen) + others.filter(was_seen):
		if picked.size() < OFFER_COUNT:
			picked.append(power)
	_add_fruit(picked, player_index, form_id, seen)
	var offers: Array[Dictionary] = []
	for power in picked:
		offers.append({"power": power, "level": _roll_level(player_index, power, min_level)})
	return offers


## A player who carries the fruit of a rare tree always finds one of its powers in the first choice of a run.
static func _add_fruit(picked: Array[PowerData], player_index: int, form_id: StringName, seen: Array[PowerData]) -> void:
	if not Grove.is_fruit_fresh(player_index):
		return
	var tree := Grove.carried(player_index)
	if picked.any(func(power: PowerData) -> bool: return power.needs_tree == tree):
		return
	var gifts := PowerCatalog.all().filter(func(power: PowerData) -> bool:
		return power.needs_tree == tree and can_offer(player_index, power, form_id))
	if gifts.is_empty():
		return
	gifts.shuffle()
	var fresh := gifts.filter(func(power: PowerData) -> bool: return not power in seen)
	var gift: PowerData = gifts[0] if fresh.is_empty() else fresh[0]
	if picked.size() < OFFER_COUNT:
		picked.append(gift)
	else:
		picked[-1] = gift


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
	var level := 3 if roll < LEVEL_3_CHANCE else (2 if roll < LEVEL_3_CHANCE + LEVEL_2_CHANCE + Grove.level_2_chance() else 1)
	return clampi(level, min_level, power.max_level()) if min_level <= power.max_level() else power.max_level()
