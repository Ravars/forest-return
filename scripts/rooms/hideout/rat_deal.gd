class_name RatDeal
extends RefCounted
## One thing a rat offers one player: what it costs, what it gives, and how its card reads.
## Prices, amounts and texts of the shop, the tea and the trades are all in this file.

enum Kind {
	POWER, UPGRADE, HEARTWOOD, CHARM, SNACK, SECOND_LIFE, # bought with scrap
	TEA, TONIC, TEND, # rest: one per visit
	SWAP, GRAFT, SOW, WATER, SELL_POWER, SELL_BLOOD, # trades
	FORGE_TEMPER, FORGE_HARDEN, FORGE_REFORGE, # blacksmith field forge: one per visit
}

const SHOP: Array[Kind] = [Kind.POWER, Kind.UPGRADE, Kind.HEARTWOOD, Kind.CHARM, Kind.SNACK, Kind.SECOND_LIFE]
const REST: Array[Kind] = [Kind.TEA, Kind.TONIC, Kind.TEND]
const TRADE: Array[Kind] = [Kind.SOW, Kind.WATER, Kind.SWAP, Kind.GRAFT, Kind.SELL_POWER, Kind.SELL_BLOOD]
const FORGE: Array[Kind] = [Kind.FORGE_TEMPER, Kind.FORGE_HARDEN, Kind.FORGE_REFORGE]
const FORGE_CHARMS: Array[StringName] = [RunCharms.WHETSTONE, RunCharms.TAR_BARK]

const POWER_PRICE: Array[int] = [45, 85, 140] # by level
const UPGRADE_PRICE: Array[int] = [70, 100] # to level 2, to level 3
const FORGE_TEMPER_PRICE := 55
const FORGE_HARDEN_PRICE := 50
const HEARTWOOD_PRICE := 70
const SNACK_PRICE := 25
const SNACK_HEAL := 0.4 # of max health
const TONIC_HEALTH := 15.0
const SOW_SEEDS := 12
const WATER_SEEDS := 10
const GRAFT_HEALTH := 20.0
const LOWEST_MAX_HEALTH := 60.0
const POWER_WORTH: Array[int] = [35, 65, 100] # scrap for a sold power, by level
const BLOOD_HEALTH := 30.0
const BLOOD_WORTH := 45

const ICON_HEART := preload("res://assets/ui/icon_power_heartwood.svg")
const ICON_SAP := preload("res://assets/ui/icon_power_sap.svg")
const ICON_SCRAP := preload("res://assets/ui/icon_scrap.svg")

var kind: Kind
var price: int = 0
var seed_price: int = 0
var used: bool = false
var power: PowerData = null # what the player gets
var level: int = 0
var given: PowerData = null # what the player hands over
var given_level: int = 0
var charm: StringName = &""


## Null when this rat has nothing of that kind for this player. `others` are the deals beside it.
static func make(p_kind: Kind, player: PlayerBase, others: Array[RatDeal] = []) -> RatDeal:
	var deal := RatDeal.new()
	deal.kind = p_kind
	var index := player.player_index
	var form := player.stats.form_id
	match p_kind:
		Kind.POWER, Kind.SOW:
			var others_powers := others.map(func(o: RatDeal) -> PowerData: return o.power)
			var offers := RunPowers.roll_offers(index, form, &"", 2 if p_kind == Kind.SOW else 1).filter(func(o: Dictionary) -> bool:
				return RunPowers.level_of(index, o["power"].id) == 0 and not o["power"] in others_powers)
			if offers.is_empty():
				return null
			deal._receive(offers[0])
			if p_kind == Kind.SOW:
				deal.seed_price = SOW_SEEDS
			else:
				deal.price = POWER_PRICE[mini(deal.level, 3) - 1]
		Kind.UPGRADE, Kind.TEND, Kind.GRAFT, Kind.WATER, Kind.FORGE_TEMPER:
			var taken := others.map(func(o: RatDeal) -> PowerData: return o.power)
			var upgrades := RunPowers.roll_upgrades(index).filter(func(o: Dictionary) -> bool: return not o["power"] in taken)
			if upgrades.is_empty():
				return null
			deal._receive(upgrades[0])
			if p_kind == Kind.UPGRADE:
				deal.price = UPGRADE_PRICE[deal.level - 2]
			elif p_kind == Kind.FORGE_TEMPER:
				deal.price = FORGE_TEMPER_PRICE
			elif p_kind == Kind.WATER:
				deal.seed_price = WATER_SEEDS
		Kind.HEARTWOOD:
			deal.price = HEARTWOOD_PRICE
		Kind.CHARM, Kind.FORGE_HARDEN:
			var pool := FORGE_CHARMS if p_kind == Kind.FORGE_HARDEN else RunCharms.COMMON
			var free := pool.filter(func(id: StringName) -> bool:
				return RunCharms.can_carry_more(index, id) and not others.any(func(o: RatDeal) -> bool: return o.charm == id))
			if free.is_empty():
				return null
			deal.charm = free.pick_random()
			deal.price = FORGE_HARDEN_PRICE if p_kind == Kind.FORGE_HARDEN else RunCharms.INFO[deal.charm]["price"]
		Kind.SECOND_LIFE:
			deal.charm = RunCharms.SECOND_LIFE
			if not RunCharms.can_carry_more(index, deal.charm):
				return null
			deal.price = RunCharms.INFO[deal.charm]["price"]
		Kind.SNACK:
			deal.price = SNACK_PRICE
		Kind.SWAP, Kind.FORGE_REFORGE:
			var loose := RunPowers.get_loose(index, form)
			if p_kind == Kind.FORGE_REFORGE:
				loose = loose.filter(func(e: Dictionary) -> bool: return int(e["level"]) == 1)
			loose.shuffle()
			for entry in loose:
				var swaps := RunPowers.get_swaps(index, entry["power"].id, form)
				if not swaps.is_empty():
					deal._give(entry)
					deal._receive({"power": swaps.pick_random(), "level": 2 if p_kind == Kind.FORGE_REFORGE else entry["level"]})
					return deal
			return null
		Kind.SELL_POWER:
			var loose := RunPowers.get_loose(index, form)
			var free := loose.filter(func(e: Dictionary) -> bool:
				return not others.any(func(o: RatDeal) -> bool: return o.given == e["power"]))
			if loose.is_empty():
				return null
			deal._give((free if not free.is_empty() else loose).pick_random())
	return deal


func _receive(offer: Dictionary) -> void:
	power = offer["power"]
	level = offer["level"]


func _give(offer: Dictionary) -> void:
	given = offer["power"]
	given_level = offer["level"]


## True when another deal changed the player so that this one makes no sense any more.
func is_stale(player: PlayerBase) -> bool:
	var index := player.player_index
	if given != null:
		if RunPowers.level_of(index, given.id) != given_level:
			return true
		if not RunPowers.get_loose(index, player.stats.form_id).any(func(e: Dictionary) -> bool: return e["power"] == given):
			return true
	if power != null:
		var owned := RunPowers.level_of(index, power.id)
		if kind == Kind.SWAP or kind == Kind.FORGE_REFORGE:
			return not power in RunPowers.get_swaps(index, given.id, player.stats.form_id)
		if kind == Kind.POWER or kind == Kind.SOW:
			return owned > 0 or not RunPowers.can_offer(index, power, player.stats.form_id)
		return owned != level - 1
	return charm != &"" and not RunCharms.can_carry_more(index, charm)


## Why the player cannot take it right now, or empty.
func blocked_reason(player: PlayerBase) -> String:
	if used:
		return "DONE"
	var health := player.health
	if health.is_dead:
		return "DOWNED"
	match kind:
		Kind.SNACK, Kind.TEA:
			if health.current_health >= health.max_health:
				return "FULL HEALTH"
		Kind.GRAFT:
			if health.max_health - GRAFT_HEALTH < LOWEST_MAX_HEALTH:
				return "TOO WEAK"
		Kind.SELL_BLOOD:
			if health.current_health <= BLOOD_HEALTH + 10.0:
				return "TOO WEAK"
	if RunPowers.seeds < seed_price:
		return "NOT ENOUGH SEEDS"
	return "" if RunPowers.scrap >= price else "NOT ENOUGH SCRAP"


## Pays and hands over. Returns false, changing nothing, when it cannot be done.
func take(player: PlayerBase) -> bool:
	if is_stale(player) or blocked_reason(player) != "" or not RunPowers.spend_scrap(price):
		return false
	RunPowers.seeds -= seed_price
	used = true
	var index := player.player_index
	if given != null:
		RunPowers.set_level(index, given.id, 0)
	if power != null:
		RunPowers.set_level(index, power.id, level)
	if charm != &"":
		RunPowers.add_charm(index, charm)
	match kind:
		Kind.HEARTWOOD:
			_change_max_health(player, RunPowers.HEARTWOOD_HEALTH)
		Kind.TONIC:
			_change_max_health(player, TONIC_HEALTH)
		Kind.GRAFT:
			_change_max_health(player, -GRAFT_HEALTH)
		Kind.SNACK:
			player.health.heal(player.health.max_health * SNACK_HEAL)
		Kind.TEA:
			player.health.heal(player.health.max_health)
		Kind.SELL_POWER:
			RunPowers.scrap += POWER_WORTH[given_level - 1]
		Kind.SELL_BLOOD:
			player.health.current_health -= BLOOD_HEALTH
			player.health.health_changed.emit(player.health.current_health, player.health.max_health)
			RunPowers.scrap += BLOOD_WORTH
	return true


static func _change_max_health(player: PlayerBase, amount: float) -> void:
	RunPowers.add_bonus_health(player.player_index, amount)
	player.health.max_health += amount
	player.health.current_health = clampf(player.health.current_health + maxf(amount, 0.0), 1.0, player.health.max_health)
	player.health.health_changed.emit(player.health.current_health, player.health.max_health)


## For TradeOfferingCard.configure().
func card(player: PlayerBase) -> Dictionary:
	var data := _describe()
	var why := blocked_reason(player)
	data["scrap_cost"] = price
	data["seed_cost"] = seed_price
	data["available"] = why == ""
	if used:
		data["cost_text"] = "SOLD" if price + seed_price > 0 else "DONE"
	elif why != "" and not why.begins_with("NOT ENOUGH"):
		data["cost_text"] = why
	return data


func _describe() -> Dictionary:
	match kind:
		Kind.POWER:
			return _power_card("NEW POWER", "\"Fell off a cart. A living one.\"")
		Kind.SOW:
			return _power_card("SOW SEEDS", "\"They remember what they were. Give them a day.\"")
		Kind.WATER:
			return _power_card("FEED WITH SEEDS", "\"Plants helping plants. Machines never thought of it.\"")
		Kind.UPGRADE:
			return _power_card("GROWTH", "\"One spoon of mulch. Stand back.\"")
		Kind.FORGE_TEMPER:
			return _power_card("TEMPER", "\"Hold it to the coals. Stronger on the other side.\"")
		Kind.TEND:
			return _power_card("TEND A POWER", "\"Hands still. Let it grow.\"")
		Kind.HEARTWOOD:
			return {"title": "HEARTWOOD", "tier": "HEALTH", "subtitle": "FOR THIS RUN", "icon": ICON_HEART,
				"effects": ["▸ +%d max health" % int(RunPowers.HEARTWOOD_HEALTH)], "flavor": "\"Dense. Heavy. Worth every bolt.\""}
		Kind.SNACK:
			return {"title": "ROOT STEW", "tier": "SNACK", "subtitle": "EAT IT HERE", "icon": ICON_SAP,
				"effects": ["▸ Heals %d%% of your health" % int(SNACK_HEAL * 100)], "flavor": "\"Don't ask what's floating in it.\""}
		Kind.CHARM, Kind.SECOND_LIFE, Kind.FORGE_HARDEN:
			var info: Dictionary = RunCharms.INFO[charm]
			return {"title": info["title"], "tier": "FORGE CHARM" if kind == Kind.FORGE_HARDEN else "CHARM", "subtitle": "FOR THIS RUN", "icon": info["icon"],
				"effects": ["▸ " + RunCharms.describe(charm)], "flavor": info["flavor"]}
		Kind.TEA:
			return {"title": "HOT TEA", "tier": "REST", "subtitle": "SIT BY THE STOVE", "icon": ICON_SAP,
				"effects": ["▸ Heals you to full health"], "flavor": "\"Sit. The robots will still be there after.\""}
		Kind.TONIC:
			return {"title": "BITTER TONIC", "tier": "REST", "subtitle": "FOR THIS RUN", "icon": ICON_HEART,
				"effects": ["▸ +%d max health" % int(TONIC_HEALTH), "▸ Does not heal your wounds"], "flavor": "\"If it burns, it's bark growing.\""}
		Kind.SWAP, Kind.FORGE_REFORGE:
			var tier_label := "REFORGE" if kind == Kind.FORGE_REFORGE else "SWAP"
			var flavor_text := "\"Melt it down, hammer it twice as sharp.\"" if kind == Kind.FORGE_REFORGE else "\"A fair trade. Both sides unhappy.\""
			return {"title": power.title, "tier": tier_label, "subtitle": "FOR %s %d" % [given.title, given_level], "icon": power.icon, "cost_text": "YOUR %s" % given.title,
				"effects": ["▸ You lose: %s, level %d" % [given.title.capitalize(), given_level], "▸ You get: %s, level %d" % [power.title.capitalize(), level], power.describe(level)],
				"flavor": flavor_text}
		Kind.GRAFT:
			var data := _power_card("GRAFT", "\"It has to grow out of something.\"")
			data["cost_text"] = "%d MAX HEALTH" % int(GRAFT_HEALTH)
			data["effects"].push_front("▸ You lose %d max health" % int(GRAFT_HEALTH))
			return data
		Kind.SELL_POWER:
			return {"title": "%d SCRAP" % POWER_WORTH[given_level - 1], "tier": "SELL", "subtitle": "FOR %s %d" % [given.title, given_level], "icon": ICON_SCRAP, "cost_text": "YOUR %s" % given.title,
				"effects": ["▸ You lose: %s, level %d" % [given.title.capitalize(), given_level], "▸ You get: %d scrap" % POWER_WORTH[given_level - 1]], "flavor": "\"Somebody else will water it.\""}
	return {"title": "%d SCRAP" % BLOOD_WORTH, "tier": "SELL", "subtitle": "FOR YOUR SAP", "icon": ICON_SCRAP, "cost_text": "%d HEALTH" % int(BLOOD_HEALTH),
		"effects": ["▸ You lose %d health now" % int(BLOOD_HEALTH), "▸ You get: %d scrap" % BLOOD_WORTH], "flavor": "\"Just a small jar. Medium jar.\""}


func _power_card(tier: String, flavor: String) -> Dictionary:
	return {"title": power.title, "tier": tier, "subtitle": "LEVEL %d" % level if level == 1 or kind == Kind.POWER or kind == Kind.SOW else "LEVEL %d → %d" % [level - 1, level],
		"icon": power.icon, "effects": [power.describe(level)], "flavor": flavor}


## Floating words over the player afterwards.
func thanks() -> String:
	match kind:
		Kind.POWER, Kind.UPGRADE, Kind.TEND, Kind.SWAP, Kind.GRAFT, Kind.SOW, Kind.WATER, Kind.FORGE_TEMPER, Kind.FORGE_REFORGE:
			return "%s %d" % [power.title, level]
		Kind.CHARM, Kind.SECOND_LIFE, Kind.FORGE_HARDEN:
			return RunCharms.INFO[charm]["title"]
		Kind.HEARTWOOD:
			return "+%d MAX HP" % int(RunPowers.HEARTWOOD_HEALTH)
		Kind.TONIC:
			return "+%d MAX HP" % int(TONIC_HEALTH)
		Kind.SELL_POWER:
			return "+%d SCRAP" % POWER_WORTH[given_level - 1]
		Kind.SELL_BLOOD:
			return "+%d SCRAP" % BLOOD_WORTH
	return "FULL HEAL!" if kind == Kind.TEA else "HEALED"
