class_name RatServiceFlow
extends Node
## Talking to the rats of a hideout: finds who stands at whom, opens the screen, and keeps what each rat
## offers until the room is left. GameUIController creates one per scene. RatNpc.service says what a rat does.

signal prompt_changed(rat: RatNpc)
signal screen_toggled(open: bool)
signal deal_taken(rat: RatNpc, deal: RatDeal)

const SCREEN_SCENE := preload("res://scenes/ui/screens/rat_trade_screen.tscn")
const REACH := 2.6
const INFO := {
	RatNpc.Service.SHOP: {"title": "Trader Rat", "portrait": "trader", "prompt": "Shop", "deals": RatDeal.SHOP, "button": "Buy",
		"line": "\"Scrap for goods, friend. No refunds, no names.\"", "empty": "\"You cleaned me out. Go on, shoo.\""},
	RatNpc.Service.REST: {"title": "Tea Keeper", "portrait": "keeper", "prompt": "Rest", "deals": RatDeal.REST, "button": "Choose",
		"line": "\"One cup each. Choose what goes in it.\"", "empty": "\"You've had yours. Go gently.\""},
	RatNpc.Service.TRADE: {"title": "Rat Elder", "portrait": "elder", "prompt": "Trade", "deals": RatDeal.TRADE, "button": "Trade",
		"line": "\"Seeds, sap, a branch or two. Never scrap.\"", "empty": "\"Nothing left between us but goodbyes.\""},
	RatNpc.Service.FORGE: {"title": "Rat Blacksmith", "portrait": "blacksmith", "prompt": "Forge", "deals": RatDeal.FORGE, "button": "Forge",
		"line": "\"Step up to the anvil. One job per stop—make it count.\"", "empty": "\"Anvil's cold for now. Give 'em hell.\""},
	RatNpc.Service.GARDEN: {"title": "Rat Gardener", "portrait": "gardener", "prompt": "Garden", "deals": RatDeal.GARDEN, "button": "Tend",
		"line": "\"Mind the sprouts! Pick one cutting for the road.\"", "empty": "\"Everything's trimmed. Carry the green upward.\""},
	RatNpc.Service.ANVIL: {"title": "Rat Blacksmith", "portrait": "blacksmith", "prompt": "Anvil", "deals": RatDeal.ANVIL, "button": "Forge",
		"home_purse": true,
		"line": "\"Bring me scrap and I'll put it into that weapon, and it will stay there.\"",
		"empty": "\"Every blade's as true as I can make it. Go break some iron.\""},
}

var screen: RatTradeScreen = null
var is_open: bool = false

var _deals: Dictionary = {} # rat instance id * 2 + player index -> Array[RatDeal]
var _at: Array[RatNpc] = [null, null] # who each player stands at
var _prompt: RatNpc = null
var _paused_by_us: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Forgets the last room's stock.
func start_visit() -> void:
	_deals.clear()


func _physics_process(_delta: float) -> void:
	if is_open or get_tree().paused:
		return
	var rats := get_tree().get_nodes_in_group(RatNpc.SERVICE_GROUP)
	var shown: RatNpc = null
	for player in CoopPlayerSpawner.get_all_players(self):
		var rat := _find_rat(player, rats)
		_at[player.player_index] = rat
		player.input_controller.set_interact_source(&"rat_service", rat != null)
		var cb := _on_interact.bind(player)
		if not player.input_controller.interact_pressed.is_connected(cb):
			player.input_controller.interact_pressed.connect(cb)
		if shown == null:
			shown = rat
	if shown != _prompt:
		_prompt = shown
		prompt_changed.emit(shown)


func _find_rat(player: PlayerBase, rats: Array[Node]) -> RatNpc:
	if player.health.is_dead:
		return null
	var best: RatNpc = null
	var best_distance := REACH
	for node in rats:
		var rat := node as RatNpc
		if rat == null or not rat.visible or rat.is_queued_for_deletion():
			continue
		var distance := rat.global_position.distance_to(player.global_position)
		if distance < best_distance:
			best = rat
			best_distance = distance
	return best


func _on_interact(player: PlayerBase) -> void:
	var rat := _at[player.player_index]
	if not is_open and not get_tree().paused and is_instance_valid(rat):
		open(rat, player)


## The rat whose prompt is showing, or null.
func get_prompt() -> RatNpc:
	return _prompt if is_instance_valid(_prompt) else null


## Replaces what stopped making sense, for example growth of a power that was traded away since.
func get_deals(rat: RatNpc, player: PlayerBase) -> Array[RatDeal]:
	var key := rat.get_instance_id() * 2 + player.player_index
	var deals: Array[RatDeal] = []
	if not _deals.has(key):
		for kind: RatDeal.Kind in INFO[rat.service]["deals"]:
			var deal := RatDeal.make(kind, player, deals)
			if deal == null and rat.service == RatNpc.Service.SHOP:
				deal = RatDeal.make(RatDeal.Kind.CHARM, player, deals)
			if deal != null:
				deals.append(deal)
	else:
		var before: Array[RatDeal] = _deals[key]
		for deal in before:
			if not deal.used and deal.is_stale(player):
				var others := before.filter(func(o: RatDeal) -> bool: return o != deal)
				var typed: Array[RatDeal] = []
				typed.assign(others)
				deal = RatDeal.make(deal.kind, player, typed)
			if deal != null:
				deals.append(deal)
	_deals[key] = deals
	return deals


func open(rat: RatNpc, player: PlayerBase) -> void:
	is_open = true
	var touch := player.input_controller.touch_controls_active # Before the screen hides the touch controls.
	if screen == null:
		screen = SCREEN_SCENE.instantiate() as RatTradeScreen
		screen.layer = 45
		screen.visible = false
		add_child(screen)
	get_tree().paused = true
	_paused_by_us = true
	player.input_controller.clear_virtual_inputs()
	screen.visible = true
	screen_toggled.emit(true)
	var info: Dictionary = INFO[rat.service]
	var who := "  ·  PLAYER %d" % (player.player_index + 1) if CoopPlayerSpawner.get_all_players(self).size() > 1 else ""
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.0)
	screen.present(info["title"] + who, info["button"], touch, info["portrait"])
	var taken: Array[RatDeal] = []
	var home_purse := bool(info.get("home_purse", false))
	while true:
		var deals := get_deals(rat, player)
		var open_deals := deals.any(func(d: RatDeal) -> bool: return not d.used)
		screen.show_deals(deals, player, info["line"] if open_deals else info["empty"], home_purse)
		var picked: int = await screen.deal_picked
		if picked < 0:
			break
		var deal := deals[picked]
		if not deal.take(player):
			UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.5)
			continue
		taken.append(deal)
		deal_taken.emit(rat, deal)
		if rat.service == RatNpc.Service.REST:
			for other in deals:
				other.used = true
			UIAudioHelper.play(self, UIAudioHelper.SFX_MASK, -2.0)
			await screen.fade_to_rest()
			break
		if rat.service == RatNpc.Service.FORGE:
			for other in deals:
				other.used = true
			UIAudioHelper.play(self, UIAudioHelper.SFX_FORGE, -2.0)
			break
		if rat.service == RatNpc.Service.GARDEN:
			for other in deals:
				other.used = true
			UIAudioHelper.play(self, UIAudioHelper.SFX_MASK, -2.0)
			break
		UIAudioHelper.play(self, UIAudioHelper.SFX_FORGE, -2.0)
	# The press that closed the screen must not also swing or dash.
	await get_tree().process_frame
	_close()
	_celebrate(rat, player, taken)


func _close() -> void:
	screen.visible = false
	is_open = false
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false
	screen_toggled.emit(false)


func _celebrate(rat: RatNpc, player: PlayerBase, taken: Array[RatDeal]) -> void:
	if taken.is_empty():
		return
	if is_instance_valid(rat):
		rat.thank()
	SharedFx.shockwave(player.get_parent(), player.global_position, 1.8, UITokens.ACCENT_LANTERN_GLOW, 0.45)
	SharedFx.burst(player.get_parent(), player.global_position + Vector3.UP, SharedFx.PETAL, UITokens.ACCENT_LANTERN_GLOW, 12, 3.5, 0.8, 0.18, 1.5)
	for i in taken.size():
		FloatingDamageNumber3D.spawn_text(player.get_parent(), player.global_position + Vector3.UP * (2.2 + 0.45 * i), taken[i].thanks(), UITokens.ACCENT_LANTERN_GLOW, 1.1)


func _exit_tree() -> void:
	if _paused_by_us:
		get_tree().paused = false
