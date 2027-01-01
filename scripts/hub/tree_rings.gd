class_name TreeRings
extends RefCounted
## The Mother Tree's rings: what she gives for good. Seeds grow a ring once. Each ring has two sides, each player wears
## one of them, and turning a ring is free. HubGarden remembers them, HubRingSpot is where they are turned.

const THICK_BARK := &"thick_bark"
const MORNING_DEW := &"morning_dew"
const SECOND_STEP := &"second_step"
const RAMMING_STEP := &"ramming_step"
const QUICK_SAP := &"quick_sap"
const RICH_SAP := &"rich_sap"
const SECOND_LOOK := &"second_look"
const EARLY_BLOOM := &"early_bloom"
const BARE_THORNS := &"bare_thorns"
const HARD_SHELL := &"hard_shell"

const BARK_HEALTH := 15.0
const DEW_HEAL := 5.0
const RAM_DAMAGE := 12.0
const RAM_PUSH := 9.0
const RAM_REACH := 1.6
const QUICK_COOLDOWN := 0.8
const RICH_DAMAGE := 0.3
const LOOKS := 2
const EARLY_LEVEL := 2
const THORNS_BELOW := 0.35
const THORNS_DAMAGE := 0.3
const SHELL_SHARE := 0.5

## In the order they open. `stage` is how green the Mother Tree must be, see MotherTree.STAGES.
const ORDER: Array[StringName] = [&"bark", &"step", &"core", &"bud", &"scar"]
const INFO := {
	&"bark": {"title": "BARK", "price": 4, "stage": 0, "sides": [
		{"id": THICK_BARK, "title": "THICK BARK", "about": "+15 max health.", "icon": preload("res://assets/ui/icon_power_heartwood.svg")},
		{"id": MORNING_DEW, "title": "MORNING DEW", "about": "Heal 5 whenever a room is cleared.", "icon": preload("res://assets/ui/icon_power_sap_harvest.svg")},
	]},
	&"step": {"title": "STEP", "price": 6, "stage": 1, "sides": [
		{"id": SECOND_STEP, "title": "SECOND STEP", "about": "One more dash before you have to wait.", "icon": preload("res://assets/ui/icon_dash.svg")},
		{"id": RAMMING_STEP, "title": "RAMMING STEP", "about": "Your dash hits robots for 12 damage and throws them back.", "icon": preload("res://assets/ui/icon_power_thorn_step.svg")},
	]},
	&"core": {"title": "CORE", "price": 8, "stage": 1, "sides": [
		{"id": QUICK_SAP, "title": "QUICK SAP", "about": "Your special is ready 20% sooner.", "icon": preload("res://assets/ui/icon_power_quick_growth.svg")},
		{"id": RICH_SAP, "title": "RICH SAP", "about": "Your special deals 30% more damage.", "icon": preload("res://assets/ui/icon_power_deep_sap.svg")},
	]},
	&"bud": {"title": "BUD", "price": 10, "stage": 2, "sides": [
		{"id": SECOND_LOOK, "title": "SECOND LOOK", "about": "Twice per run, swap the powers on offer for new ones.", "icon": preload("res://assets/ui/icon_trade.svg")},
		{"id": EARLY_BLOOM, "title": "EARLY BLOOM", "about": "The first power of every run is level 2 or higher.", "icon": preload("res://assets/ui/icon_power_self_bloom.svg")},
	]},
	&"scar": {"title": "SCAR", "price": 14, "stage": 3, "sides": [
		{"id": BARE_THORNS, "title": "BARE THORNS", "about": "Deal 30% more damage while below 35% health.", "icon": preload("res://assets/ui/icon_power_thornskin.svg")},
		{"id": HARD_SHELL, "title": "HARD SHELL", "about": "The first hit you take in every room hurts half as much.", "icon": preload("res://assets/ui/icon_charm_tar_bark.svg")},
	]},
}
const STAGE_WORDS: Array[String] = ["", "Opens when she has leaves", "Opens when she has flowers", "Opens when she is in full bloom"]


static func stage_now() -> int:
	return MotherTree.stage_for(HubGarden.life())


static func is_grown(ring: StringName) -> bool:
	return HubGarden.ring_side(ring, 0) >= 0


## A grown ring stays, even if the garden should ever get poorer.
static func is_open(ring: StringName) -> bool:
	return is_grown(ring) or stage_now() >= int(INFO[ring]["stage"])


static func can_grow(ring: StringName) -> bool:
	return not is_grown(ring) and is_open(ring) and HubGarden.seeds >= int(INFO[ring]["price"])


## Pays for a new ring, or turns one that is there. False when it cannot be done.
static func choose(ring: StringName, player_index: int, side: int) -> bool:
	if not is_grown(ring):
		if not can_grow(ring) or not HubGarden.grow_ring(ring, int(INFO[ring]["price"]), side):
			return false
	else:
		HubGarden.turn_ring(ring, player_index, side)
	RunPowers.revision += 1 # The players put on what changed.
	return true


static func is_worn(player_index: int, side_id: StringName) -> bool:
	for ring in ORDER:
		var sides: Array = INFO[ring]["sides"]
		for side in sides.size():
			if sides[side]["id"] == side_id:
				return HubGarden.ring_side(ring, player_index) == side
	return false


static func health(player_index: int) -> float:
	return BARK_HEALTH if is_worn(player_index, THICK_BARK) else 0.0


## What the cards of this player's next reward start at.
static func lowest_level(player_index: int) -> int:
	return EARLY_LEVEL if is_worn(player_index, EARLY_BLOOM) and RunPowers.get_owned(player_index).is_empty() else 1


static func looks_left(player_index: int) -> int:
	return maxi(LOOKS - RunPowers.looks_used[player_index], 0) if is_worn(player_index, SECOND_LOOK) else 0
