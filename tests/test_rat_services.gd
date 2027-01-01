extends SceneTree
## Rat hideouts: earning scrap, talking to the rats, buying, resting, trading, charms, second life, both players.

const FLOOR1 := preload("res://scenes/rooms/floor1_run.tscn")
const MIN_CHECKS := 50

var _failures: int = 0
var _checks: int = 0
var run: RoomRunManager
var tank: PlayerBase
var ui: GameUIController
var flow: RatServiceFlow


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	print("  [%s] %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	seed(11)
	# `-- visit`, `-- rooms`, `-- charms`, `-- deals` or `-- coop` runs one part, so they can run side by side.
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "visit" in parts:
		await _start_run()
		await _test_scrap()
		await _test_shop()
		await _test_rest()
		await _test_trade()
		await _end_run()
	if parts.is_empty() or "rooms" in parts:
		await _start_run()
		await _test_every_room()
		await _end_run()
	if parts.is_empty() or "charms" in parts:
		await _start_run()
		await _test_charms()
		await _end_run()
	if parts.is_empty() or "deals" in parts:
		_test_deal_logic()
	if parts.is_empty() or "coop" in parts:
		await _test_two_players()
	if parts.is_empty():
		_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("RAT SERVICES: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _start_run() -> void:
	RunPowers.scrap = 99
	run = FLOOR1.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	run.room_pool = run.room_pool.duplicate() as FloorRoomPool
	root.add_child(run)
	await _frames(6)
	tank = run.player as PlayerBase
	if not is_instance_valid(tank):
		tank = CoopPlayerSpawner.get_all_players(run)[0]
	tank.input_controller.use_simulated_input = true
	ui = run.get_node(^"GameUI") as GameUIController
	flow = ui.rat_services


func _end_run() -> void:
	run.queue_free()
	await _frames(2)


func _go_to_hideout(index: int) -> void:
	run.load_hideout_room(run.room_pool.hideout_room_scenes[index])
	await _frames(4)


func _rat(service: RatNpc.Service) -> RatNpc:
	for node in get_nodes_in_group(RatNpc.SERVICE_GROUP):
		if (node as RatNpc).service == service and not node.is_queued_for_deletion():
			return node as RatNpc
	return null


## In front of the rat, then the attack button, as a player would.
func _talk_to(service: RatNpc.Service, player: PlayerBase = tank) -> RatNpc:
	var rat := _rat(service)
	player.global_position = rat.global_position - rat.global_basis.z * 1.5
	player.velocity = Vector3.ZERO
	await _frames(4)
	player.input_controller.press_simulated_action(&"attack_light")
	player.input_controller.release_simulated_action(&"attack_light")
	await _frames(3)
	return rat


func _deal(rat: RatNpc, kind: RatDeal.Kind, player: PlayerBase = tank) -> int:
	var deals := flow.get_deals(rat, player)
	for i in deals.size():
		if deals[i].kind == kind:
			return i
	return -1


func _press(index: int) -> void:
	flow.screen._guard = 0.0
	flow.screen._cards[index].pressed.emit()
	await _frames(3)


func _leave() -> void:
	flow.screen._guard = 0.0
	flow.screen._back_button.pressed.emit()
	await _frames(4)


func _test_scrap() -> void:
	print("-- scrap")
	_check(RunPowers.scrap == 0 and RunPowers.seeds == 0, "A new run starts without scrap or seeds")
	_check(ui.hud._seed_counter.amount == 0 and ui.hud._scrap_counter.amount == 0, "The HUD shows the real scrap and seeds")
	var enemy := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as EnemyBase
	run.current_room_instance.add_child(enemy)
	enemy.global_position = tank.global_position + Vector3(3, 0.2, 0)
	await _frames(2)
	run._on_wave_enemy_spawned(enemy)
	var worth := RoomRunManager.scrap_worth(enemy)
	enemy.health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, tank))
	await _frames(2)
	_check(worth > 2 and RunPowers.scrap == worth, "A fallen enemy leaves scrap (%d)" % RunPowers.scrap)
	var before := RunPowers.scrap
	run.room_pool.hideout_door_chance = 0.4
	run.room_pool.chamber_scene_path = ""
	run.current_room_index = run.get_rooms_before_boss() - 1
	run.force_win_current_room()
	await _frames(3)
	_check(RunPowers.scrap >= before + RoomRunManager.ROOM_CLEAR_SCRAP, "Clearing the room pays too (%d)" % RunPowers.scrap)
	_check(run.has_hideout_door_offered(), "The last room before the boss room always offers the rats if they were never visited")
	var door: RoomExitDoor = run.active_doors.back()
	_check(door._reward_sign != null and door._reward_sign.visible, "The rats' door has its own sign")
	run.current_room_index = 1


func _test_shop() -> void:
	print("-- shop")
	tank.health.current_health = 50.0
	await _go_to_hideout(0)
	_check(is_equal_approx(tank.health.current_health, 50.0), "Walking in does not heal: resting is a choice")
	RunPowers.set_level(0, &"thornskin", 1)
	RunPowers.scrap = 1000
	var rat := await _talk_to(RatNpc.Service.SHOP)
	_check(flow.is_open and paused and flow.screen.visible, "Attack beside the trader opens the shop instead of swinging")
	_check(tank.state_machine.get_current_state_name() == &"Idle_Combat", "And the player did not swing")
	var deals := flow.get_deals(rat, tank)
	_check(deals.size() == 6, "Six goods on the cart (%d)" % deals.size())
	flow.screen._guard = 1.0
	flow.screen._cards[0].pressed.emit()
	await _frames(1)
	_check(RunPowers.scrap == 1000, "A press right after opening buys nothing")
	for kind in RatDeal.SHOP:
		var i := _deal(rat, kind)
		if i < 0:
			_check(false, "The shop has %s" % RatDeal.Kind.keys()[kind])
			continue
		var deal := flow.get_deals(rat, tank)[i]
		var money := RunPowers.scrap
		var max_health := tank.health.max_health
		var health := tank.health.current_health
		var charms := RunPowers.charm_count(0, deal.charm) if deal.charm != &"" else 0
		await _press(i)
		var got := false
		match kind:
			RatDeal.Kind.POWER, RatDeal.Kind.UPGRADE:
				got = RunPowers.level_of(0, deal.power.id) == deal.level
			RatDeal.Kind.HEARTWOOD:
				got = is_equal_approx(tank.health.max_health, max_health + 20.0)
			RatDeal.Kind.SNACK:
				got = tank.health.current_health > health
			_:
				got = RunPowers.charm_count(0, deal.charm) == charms + 1
		_check(got and RunPowers.scrap == money - deal.price and deal.used, "%s bought for %d" % [deal.card(tank)["title"], deal.price])
		await _press(i)
		_check(RunPowers.scrap == money - deal.price, "  and only once")
	await _leave()
	_check(not flow.is_open and not paused, "Leaving closes the shop and the game goes on")
	RunPowers.scrap = 0
	await _go_to_hideout(1)
	rat = await _talk_to(RatNpc.Service.SHOP)
	var heartwood := _deal(rat, RatDeal.Kind.HEARTWOOD)
	var max_before := tank.health.max_health
	await _press(heartwood)
	_check(is_equal_approx(tank.health.max_health, max_before) and RunPowers.scrap == 0, "New room, new goods, but nothing without scrap")
	await _leave()


func _test_rest() -> void:
	print("-- rest")
	tank.health.current_health = 40.0
	var rat := await _talk_to(RatNpc.Service.REST)
	_check(flow.is_open, "The tea keeper opens the resting choice")
	flow.screen._guard = 0.0
	flow.screen._cards[_deal(rat, RatDeal.Kind.TEA)].pressed.emit()
	for _i in 200:
		await process_frame
		await physics_frame
		if not flow.is_open:
			break
	_check(is_equal_approx(tank.health.current_health, tank.health.max_health), "Tea heals to full")
	_check(not flow.is_open and not paused, "Resting closes by itself")
	_check(flow.get_deals(rat, tank).all(func(d: RatDeal) -> bool: return d.used), "One rest per visit")


func _test_trade() -> void:
	print("-- trade")
	RunPowers.set_level(0, &"thornskin", 2)
	var rat := await _talk_to(RatNpc.Service.TRADE)
	_check(flow.is_open, "The elder opens the trades")
	var i := _deal(rat, RatDeal.Kind.SWAP)
	var swap := flow.get_deals(rat, tank)[i]
	await _press(i)
	_check(RunPowers.level_of(0, swap.given.id) == 0 and RunPowers.level_of(0, swap.power.id) == swap.given_level, "%s %d swapped for %s" % [swap.given.title, swap.given_level, swap.power.title])
	i = _deal(rat, RatDeal.Kind.SELL_POWER)
	_check(i >= 0 and not flow.get_deals(rat, tank)[i].is_stale(tank), "What was on offer before the swap still makes sense")
	i = _deal(rat, RatDeal.Kind.SELL_BLOOD)
	var health := tank.health.current_health
	RunPowers.scrap = 0
	await _press(i)
	_check(RunPowers.scrap == RatDeal.BLOOD_WORTH and is_equal_approx(tank.health.current_health, health - RatDeal.BLOOD_HEALTH), "Health sold for scrap")
	i = _deal(rat, RatDeal.Kind.SOW)
	var sow := flow.get_deals(rat, tank)[i]
	RunPowers.seeds = RatDeal.SOW_SEEDS - 1
	await _press(i)
	_check(not sow.used and RunPowers.seeds == RatDeal.SOW_SEEDS - 1, "Sowing needs enough seeds")
	RunPowers.seeds = RatDeal.SOW_SEEDS + RatDeal.WATER_SEEDS
	await _leave()
	rat = await _talk_to(RatNpc.Service.TRADE)
	await _press(_deal(rat, RatDeal.Kind.SOW))
	_check(sow.used and RunPowers.level_of(0, sow.power.id) == sow.level and RunPowers.seeds == RatDeal.WATER_SEEDS, "Seeds sown: %s %d" % [sow.power.title, sow.level])
	i = _deal(rat, RatDeal.Kind.WATER)
	var water := flow.get_deals(rat, tank)[i]
	await _press(i)
	_check(RunPowers.level_of(0, water.power.id) == water.level and RunPowers.seeds == 0, "Seeds fed to %s: level %d" % [water.power.title, water.level])
	await _leave()
	tank.global_position = Vector3(0, 0.1, 2.6)
	await _frames(4)


func _test_every_room() -> void:
	print("-- rooms")
	for path in ["res://resources/rooms/floor1_room_pool.tres", "res://resources/rooms/floor2_room_pool.tres"]:
		var pool := load(path) as FloorRoomPool
		_check(pool.hideout_room_scenes.size() == 2 and pool.hideout_door_chance > 0.0, "%s leads to the rats" % pool.floor_code)
	for index in 2:
		await _go_to_hideout(index)
		for service in [RatNpc.Service.SHOP, RatNpc.Service.REST, RatNpc.Service.TRADE]:
			var rat := _rat(service)
			_check(rat != null, "Room %d has %s" % [index + 1, RatNpc.Service.keys()[service]])
			var entry := run.current_room_instance.get_node(^"InteriorSlots/EntryPoint") as Node3D
			_check(await _can_walk(entry.global_position, rat), "  and the player can walk up to them")


## Steers a real player from the entry to the rat, trying to slip around what is in the way.
func _can_walk(from: Vector3, rat: RatNpc) -> bool:
	for detour: float in [0.0, 0.7, -0.7, 1.2, -1.2]:
		tank.global_position = from
		tank.velocity = Vector3.ZERO
		for step in 260:
			var to := rat.global_position - tank.global_position
			to.y = 0.0
			if step < 70:
				to = to.rotated(Vector3.UP, detour)
			tank.input_controller.set_simulated_move(to.normalized())
			await physics_frame
			if ui.rat_services._find_rat(tank, get_nodes_in_group(RatNpc.SERVICE_GROUP)) == rat:
				tank.input_controller.set_simulated_move(Vector3.ZERO)
				return true
	tank.input_controller.set_simulated_move(Vector3.ZERO)
	return false


func _test_charms() -> void:
	print("-- charms")
	RunPowers.clear_all()
	await _frames(2)
	var attack := tank.get_combo_attack(0)
	var plain := attack.build_hit_data(Vector3.FORWARD, tank).damage
	RunPowers.add_charm(0, RunCharms.WHETSTONE, 2)
	RunPowers.add_charm(0, RunCharms.TAR_BARK)
	RunPowers.add_charm(0, RunCharms.OILED_ROOTS)
	RunPowers.add_charm(0, RunCharms.MAGNET)
	RunPowers.add_charm(0, RunCharms.SECOND_LIFE)
	await _frames(2)
	_check(is_equal_approx(attack.build_hit_data(Vector3.FORWARD, tank).damage, plain * 1.2), "Two whetstones: 20% more damage")
	_check(is_equal_approx(tank.health.damage_multiplier, 0.92), "Tar bark: 8% less damage taken")
	tank.movement.set_move_direction(Vector3.FORWARD)
	_check(is_equal_approx(tank.movement._desired_horizontal_velocity.length(), tank.stats.move_speed * 1.07), "Oiled roots: 7% faster")
	tank.movement.stop_horizontal()
	RunPowers.scrap = 0
	_check(RunPowers.find_scrap(20) == 25, "Magnet ring: a quarter more scrap")
	_check(ui.hud._revive_row.get_child_count() >= 5, "The HUD shows the charms")
	var died := [0]
	tank.player_died.connect(func() -> void: died[0] += 1)
	tank.hurtbox.invulnerable = false
	tank.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, run))
	_check(not tank.health.is_dead and died[0] == 0 and is_equal_approx(tank.health.current_health, tank.health.max_health * 0.5), "The Phoenix Seed brings the player back with half health")
	tank.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, run))
	_check(not tank.health.is_dead, "Nothing hurts for a moment after")
	_check(RunPowers.charm_count(0, RunCharms.SECOND_LIFE) == 0, "The seed is used up")
	tank._spared_remaining = 0.0
	tank.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, run))
	_check(tank.health.is_dead and died[0] == 1, "The second fall is real")
	RunPowers.start_new_run()
	_check(RunPowers.scrap == 0 and RunPowers.charm_count(0, RunCharms.WHETSTONE) == 0 and RunPowers.bonus_health(0) == 0.0, "A new run takes everything back")


## Random visits: no trade may leave a power that cannot work, and nothing may be given twice.
func _test_deal_logic() -> void:
	print("-- 150 random visits")
	var player := (load("res://scenes/player/tank/player_tank.tscn") as PackedScene).instantiate() as PlayerTank
	root.add_child(player)
	var sound := true
	var prices := true
	for _i in 150:
		RunPowers.clear_all()
		RunPowers.scrap = 500
		RunPowers.seeds = randi_range(0, 40)
		player.health.initialize(140.0)
		player.health.current_health = 100.0
		for _n in randi_range(0, 7):
			var offers := RunPowers.roll_offers(0, player.stats.form_id)
			if not offers.is_empty():
				RunPowers.set_level(0, offers[0]["power"].id, offers[0]["level"])
		for kinds: Array[RatDeal.Kind] in [RatDeal.SHOP, RatDeal.TRADE]:
			var deals: Array[RatDeal] = []
			for kind in kinds:
				var deal := RatDeal.make(kind, player, deals)
				if deal != null:
					deals.append(deal)
			deals.shuffle()
			for deal in deals:
				var money := RunPowers.scrap
				var could := not deal.is_stale(player) and deal.blocked_reason(player) == ""
				var took := deal.take(player)
				prices = prices and took == could and RunPowers.scrap >= 0 and RunPowers.seeds >= 0 and (took or RunPowers.scrap == money)
				prices = prices and not deal.card(player)["title"].is_empty()
		for entry in RunPowers.get_owned(0):
			if not RunPowers._has_what_it_needs(0, entry["power"], player.stats.form_id):
				sound = false
				print("    left useless: ", entry["power"].title)
	_check(sound, "No deal leaves a power that cannot work")
	_check(prices, "Every deal is taken when it can be, and refused when it cannot")
	RunPowers.clear_all()
	player.free()


func _test_two_players() -> void:
	print("-- two players")
	var csm := root.get_node(^"CoopSessionManager")
	csm.assign_slot(1, csm.DeviceType.JOYPAD, 0)
	await _start_run()
	await _go_to_hideout(1)
	var second := CoopPlayerSpawner.find_player_by_index(run, 1)
	_check(second != null, "Two players in the room")
	second.input_controller.use_simulated_input = true
	RunPowers.scrap = 100
	var rat := await _talk_to(RatNpc.Service.SHOP, second)
	_check(flow.is_open and flow.screen._heading.text.ends_with("PLAYER 2"), "The second player shops for themself")
	await _press(_deal(rat, RatDeal.Kind.HEARTWOOD, second))
	_check(RunPowers.bonus_health(1) == 20.0 and RunPowers.bonus_health(0) == 0.0 and RunPowers.scrap == 30, "Shared scrap, own goods")
	await _leave()
	run.queue_free()
	csm.reset_to_solo()
	RunPowers.start_new_run()
	await _frames(2)
