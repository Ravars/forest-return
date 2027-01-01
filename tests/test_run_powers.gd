extends SceneTree
## Run powers and door rewards: every power goes off through the same "Try" setup the F2 panel uses,
## then the reward loop is played: pod, choice, door signs, carry-over, reset.

const ARENA := preload("res://scenes/test/power_test_arena.tscn")
const RUN := preload("res://scenes/rooms/floor1_run.tscn")
## Fewer checks than this means a script error cut the test short.
const MIN_CHECKS := 17

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	print("  [PASS] " if cond else "  [FAIL] ", msg)
	if not cond:
		_failures += 1
		push_error("  [FAIL] " + msg)


func _step(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


## Waits in game time, not frames: hit-stop slows the clock, and how many frames it lasts depends on
## the machine and on --fixed-fps. Stops early once `done` is true, and says whether it was.
func _wait_game_time(seconds: float, done: Callable = Callable()) -> bool:
	var passed := 0.0
	var frames := 0
	while passed < seconds and frames < 6000:
		await physics_frame
		frames += 1
		passed += root.get_physics_process_delta_time()
		if done.is_valid() and done.call():
			return true
	return false


func _run_tests() -> void:
	seed(7)
	# `-- tank`, `-- stalker`, `-- rose` or `-- loop` runs one part, so they can run side by side.
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "tank" in parts:
		await _test_every_power(PlayerForms.TANK)
	if parts.is_empty() or "stalker" in parts:
		await _test_every_power(PlayerForms.STALKER)
	if parts.is_empty() or "rose" in parts:
		await _test_every_power(PlayerForms.ROSE)
	if parts.is_empty() or "loop" in parts:
		_test_offers()
		await _test_reward_loop()
		await _test_two_players()
	_assert(_checks >= MIN_CHECKS * (4 if parts.is_empty() else 1), "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	printerr("quitting")
	quit(1 if _failures > 0 else 0)


func _test_every_power(form: StringName) -> void:
	print("--- Powers with ", form)
	PlayerForms.select(0, form)
	RunPowers.clear_all()
	var arena := ARENA.instantiate() as EnemyTestArenaController
	root.add_child(arena)
	current_scene = arena
	await _step(8)
	var boot := root.get_node_or_null("DevBoot")
	var console: Node = boot.console
	_assert(console.is_open and console.current_page == &"powers", "The Power Test Arena opens with the DevConsole Powers page pinned")
	var player := CoopPlayerSpawner.find_player_by_index(arena, 0)
	_assert(player != null and player.stats.form_id == form, "Playing the right form")
	var triggers := {}
	var powers_comp := PlayerPowers.of(player)
	powers_comp.power_triggered.connect(func(id: StringName) -> void: triggers[id] = int(triggers.get(id, 0)) + 1)
	for power in PowerCatalog.all() + PowerCatalog.all_grafts():
		if power.is_graft() and power.form != form:
			continue
		RunPowers.clear_all()
		triggers.clear()
		player.global_position = Vector3(0.0, 0.1, 0.0)
		player.health.heal(999.0)
		console.tryout.try_power(player, power.id)
		var went_off: bool = await _wait_game_time(2.8, func() -> bool: return int(triggers.get(power.id, 0)) > 0)
		_assert(went_off, "%s goes off" % power.title)
		if power.id == &"caustic" or power.id == &"root_grip":
			var weakened: bool = await _wait_game_time(0.3, func() -> bool:
				return get_nodes_in_group(&"enemies").any(func(e: EnemyBase) -> bool: return e.health.damage_multiplier > 1.15))
			_assert(weakened, "%s raises the damage taken" % power.title)
		if power.id == &"sweet_escape":
			_assert(player.health.current_health > player.health.max_health - 30.0, "Sweet Escape really heals")
		await _wait_game_time(0.5)
	RunPowers.clear_all()
	console.tryout.clear_dummies()
	console.close_console()
	arena.queue_free()
	current_scene = null
	PlayerForms.select(0, PlayerForms.TANK)
	await _step(4)


func _test_offers() -> void:
	print("--- Offers")
	RunPowers.clear_all()
	var clean := true
	var favoured := true
	for i in range(200):
		var offers := RunPowers.roll_offers(0, PlayerForms.TANK, &"thorn")
		var ids := offers.map(func(o: Dictionary) -> StringName: return o["power"].id)
		clean = clean and offers.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2]
		clean = clean and not offers.any(func(o: Dictionary) -> bool: return o["power"].is_graft())
		favoured = favoured and offers[0]["power"].family == "thorn" and offers[1]["power"].family == "thorn"
		clean = clean and not offers.any(func(o: Dictionary) -> bool: return o["power"].is_combined() or o["power"].id == &"caustic")
	_assert(clean, "Three different powers, none that would do nothing yet")
	_assert(favoured, "A Thorn reward leads with two Thorn powers")
	_assert(not RunPowers.can_offer(0, PowerCatalog.find(&"root_grip"), PlayerForms.ROSE), "Root Grip waits until the Rose can root")
	RunPowers.set_level(0, &"slick_step", 3)
	RunPowers.set_level(0, &"thornskin", 1)
	_assert(RunPowers.can_offer(0, PowerCatalog.find(&"swamp_briar"), PlayerForms.TANK), "Thorn and Sludge unlock Swamp Briar")
	_assert(not RunPowers.can_offer(0, PowerCatalog.find(&"slick_step"), PlayerForms.TANK), "A power at its highest level is not offered")
	var growth := RunPowers.roll_upgrades(0)
	_assert(growth.size() == 1 and growth[0]["power"].id == &"thornskin" and growth[0]["level"] == 2, "Growth offers the next level of an owned power")


func _test_two_players() -> void:
	print("--- Two players")
	var csm := root.get_node(^"CoopSessionManager")
	csm.assign_slot(1, csm.DeviceType.JOYPAD, 0)
	RunPowers.start_new_run()
	var arena := ARENA.instantiate() as EnemyTestArenaController
	root.add_child(arena)
	await _step(8)
	var players := CoopPlayerSpawner.get_all_players(arena)
	_assert(players.size() == 2, "Two players in the arena")
	var flow := arena.game_ui.rewards
	flow.open_reward({"id": &"thorn", "min_level": 1})
	for expected in ["PLAYER 1", "PLAYER 2"]:
		for _i in range(4):
			await process_frame
		_assert(paused and flow.screen._sub_label.text.begins_with(expected), "%s gets their own choice" % expected)
		flow.screen._guard = 0.0
		(flow.screen._cards_container.get_child(0) as Button).pressed.emit()
	for _i in range(4):
		await process_frame
	_assert(not paused and RunPowers.get_owned(0).size() == 1 and RunPowers.get_owned(1).size() == 1, "Each player ends up with one power")
	arena.queue_free()
	csm.reset_to_solo()
	RunPowers.start_new_run()
	await _step(3)


func _test_reward_loop() -> void:
	print("--- Reward loop")
	var run := RUN.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	run.room_pool = run.room_pool.duplicate() as FloorRoomPool
	run.room_pool.hideout_door_chance = 0.0
	run.room_pool.chamber_scene_path = ""
	root.add_child(run)
	await _step(8)
	_assert(RunPowers.get_owned(0).is_empty(), "A new run starts without powers")
	var ui := run.get_node(^"GameUI") as GameUIController
	var flow := ui.rewards
	_assert(RunRewards.is_power(run.room_reward), "Room 1 always gives a power")
	run.force_win_current_room()
	await _step(3)
	var pods := get_nodes_in_group(&"reward_pod")
	_assert(pods.size() == 1, "Clearing the room drops one pod")
	var signs := run.active_doors.map(func(d: RoomExitDoor) -> StringName: return d.reward_id)
	_assert(signs.all(func(id: StringName) -> bool: return RunRewards.INFO.has(id)) and signs[0] != signs[1], "Doors show two different rewards %s" % [signs])

	# Walk into the pod.
	run.player.global_position = (pods[0] as Node3D).global_position
	await _step(60)
	_assert(flow.is_choosing and paused, "Touching the pod opens the choice and pauses the game")
	for _i in range(40):
		await process_frame
	var cards := flow.screen._cards_container.get_children()
	flow.screen._guard = 0.0
	(cards[1] as Button).pressed.emit()
	for _i in range(4):
		await process_frame
	_assert(not paused and not flow.is_choosing and RunPowers.get_owned(0).size() == 1, "Choosing gives one power and resumes the game")
	_assert((ui.hud._boon_col.get_child(0) as BoonSocket).filled and ui.hud._boon_col.get_children().filter(func(s: Node) -> bool: return (s as Control).visible).size() == 1, "The HUD shows exactly that power")
	_assert(RunPowers.unclaimed.is_empty(), "The pod is used up")

	# The door decides the next reward; an unopened pod comes along.
	run.active_doors[0].set_reward(RunRewards.HEARTWOOD)
	run.active_doors[0].door_chosen.emit(run.active_doors[0])
	await _step(6)
	_assert(run.room_reward == RunRewards.HEARTWOOD, "The next room holds what the door showed")
	run.force_win_current_room()
	await _step(3)
	run.active_doors[0].door_chosen.emit(run.active_doors[0])
	await _step(6)
	pods = get_nodes_in_group(&"reward_pod")
	_assert(run.current_room_index == 3 and pods.size() == 1 and pods[0].reward["id"] == RunRewards.HEARTWOOD, "A pod left behind follows into the next room")
	var tank := run.player as PlayerBase
	var before := tank.health.max_health
	(pods[0] as RewardPod).claim()
	await _step(3)
	_assert(tank.health.max_health == before + RunPowers.HEARTWOOD_HEALTH and not paused, "Heartwood raises health without a menu")
	var rose := PlayerForms.swap(tank, PlayerForms.ROSE)
	_assert(rose.health.max_health == rose.stats.max_health + RunPowers.HEARTWOOD_HEALTH, "The bonus survives changing form")

	run.queue_free()
	await _step(3)
	RunPowers.keep_between_runs = true
	RunPowers.start_new_run()
	_assert(RunPowers.get_owned(0).size() == 1, "The test option keeps powers between runs")
	RunPowers.keep_between_runs = false
	RunPowers.start_new_run()
	_assert(RunPowers.get_owned(0).is_empty() and RunPowers.bonus_health(0) == 0.0, "A new run clears everything")
