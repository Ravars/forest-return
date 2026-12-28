extends SceneTree
## Headless verification test for DevConsole actions across Floor1Run, Floor1BossFight, and Floor4Run.

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running DevConsole World/Combat Verification Suite ===")
	var boot := root.get_node_or_null(^"DevBoot")
	_assert(boot != null and boot.console != null, "DevBoot autoload provides DevConsole")
	var console: Node = boot.console
	console.auto_change_scene = false

	# --- 1. Floor 1 Run ---
	var run_root := (load("res://scenes/rooms/floor1_run.tscn") as PackedScene).instantiate() as RoomRunManager
	root.add_child(run_root)
	current_scene = run_root
	await _step_physics(4)

	_assert(not console.is_open, "DevConsole starts closed")
	console.toggle()
	_assert(console.is_open, "toggle() opens DevConsole")
	console.close_console()

	# Heal Player
	var tank := run_root.player as PlayerBase
	tank.hurtbox.receive_hit(HitData.create(50.0, HitData.HitStrength.MID, 3.0, Vector3.BACK, run_root))
	await _step_physics(1)
	_assert(tank.health.current_health < tank.health.max_health, "Player took damage before Heal test")
	console.run_line("heal")
	_assert(is_equal_approx(tank.health.current_health, tank.health.max_health), "'heal' restores full HP")

	# Win Level -> cancels remaining waves and unlocks doors immediately
	console.run_line("win")
	await _step_physics(3)
	_assert(run_root.is_room_cleared(), "'win' clears all waves and unlocks doors")

	# Reroll Current Room -> picks a different room WITHOUT changing current_room_index!
	var prev_room := run_root.current_room_scene
	console.run_line("reroll")
	await _step_physics(4)
	_assert_eq(run_root.current_room_index, 1, "'reroll' keeps room index at #1")
	_assert(run_root.current_room_scene != prev_room, "'reroll' picks a different room")

	# Next Room / Boss (5-Room Rule) -> advances 1->2->3->4->5, then triggers Boss Fight on Room #5!
	run_root.auto_change_scene_to_boss = false
	var boss_requests: Array[String] = []
	run_root.boss_transition_requested.connect(func(p: String) -> void:
		boss_requests.append(p)
	)
	prev_room = run_root.current_room_scene
	console.run_line("next")
	await _step_physics(4)
	_assert_eq(run_root.current_room_index, 2, "'next' advances to room #2")
	_assert(run_root.current_room_scene != prev_room, "'next' picks a different room")

	# Advance to Room #5 and verify next call requests Boss Fight
	console.run_line("next") # -> #3
	await _step_physics(2)
	console.run_line("next") # -> #4
	await _step_physics(2)
	console.run_line("next") # -> #5
	await _step_physics(2)
	_assert_eq(run_root.current_room_index, 5, "Reached room #5 via 'next'")
	_assert(boss_requests.is_empty(), "Did not jump to boss before clearing room #5")
	console.run_line("next") # On Room #5 -> triggers Boss!
	await _step_physics(2)
	_assert(boss_requests.size() == 1 and boss_requests[0] == "res://scenes/rooms/floor1_boss_fight.tscn", "'next' on Room #5 follows 5-room rule and triggers Floor 1 Boss")

	# Trigger Wave 1, wait for at least 1 enemy to land, then test kill all
	run_root.wave_director.trigger_encounter_now()
	for _i in range(90):
		await physics_frame
		if run_root.active_enemies.size() >= 1:
			break
	var kill_res: Dictionary = console.run_line("kill all")
	await _step_physics(2)
	_assert(kill_res["ok"] and run_root.active_enemies.any(func(e: EnemyBase) -> bool: return not is_instance_valid(e) or e.health.is_dead), "'kill all' kills landed enemies")

	# Die / Kill Player
	console.run_line("die")
	await _step_physics(2)
	_assert(tank.health.is_dead, "'die' kills player")
	var ui := run_root.get_node(^"GameUI") as GameUIController
	_assert(ui.death_screen.visible, "'die' opens ReabsorbedSummaryScreen")

	run_root.queue_free()
	current_scene = null
	await _step_physics(2)

	# --- 2. Floor 1 Boss Fight ---
	var boss_root := (load("res://scenes/rooms/floor1_boss_fight.tscn") as PackedScene).instantiate() as HarvesterBossArenaController
	root.add_child(boss_root)
	current_scene = boss_root
	await _step_physics(4)

	var boss_res: Dictionary = console.run_line("kill boss")
	await _step_physics(2)
	_assert(boss_res["ok"], "'kill boss' succeeds in boss fight")
	_assert(boss_root.boss.health.is_dead, "'kill boss' kills HarvesterBoss even during intro")

	boss_root.queue_free()
	current_scene = null
	await _step_physics(2)

	# --- 2b. Floor 4 Run (5-room rule -> Floor 4 Boss) ---
	var f4_run := (load("res://scenes/rooms/floor4_run.tscn") as PackedScene).instantiate() as RoomRunManager
	f4_run.auto_change_scene_to_boss = false
	root.add_child(f4_run)
	current_scene = f4_run
	await _step_physics(4)

	var f4_boss_requests: Array[String] = []
	f4_run.boss_transition_requested.connect(func(p: String) -> void:
		f4_boss_requests.append(p)
	)
	for _r in range(4):
		console.run_line("next")
		await _step_physics(2)
	_assert_eq(f4_run.current_room_index, 5, "Floor 4 reached room #5 via 'next'")
	_assert(f4_boss_requests.is_empty(), "Floor 4 did not jump to boss before room #5")
	console.run_line("next")
	await _step_physics(2)
	_assert(f4_boss_requests.size() == 1 and f4_boss_requests[0] == "res://scenes/rooms/floor4_boss_fight.tscn", "Floor 4 'next' on Room #5 triggers Floor 4 Boss")

	f4_run.queue_free()
	current_scene = null
	await _step_physics(2)

	# --- 3. PlaytestMainMenu Floor direct play buttons ---
	var menu := (load("res://scenes/temp_playtest/playtest_main_menu.tscn") as PackedScene).instantiate() as PlaytestMainMenu
	_assert(menu != null, "Loaded playtest_main_menu.tscn")
	root.add_child(menu)
	await _step_physics(2)
	_assert(menu._btn_play_floor2 != null, "PlaytestMainMenu has BtnPlayFloor2 button")
	_assert(menu._btn_play_floor2.text.contains("Floor 2"), "BtnPlayFloor2 labeled for Floor 2")
	_assert(PlaytestMainMenu.FLOOR2_RUN_SCENE == "res://scenes/rooms/floor2_run.tscn", "FLOOR2_RUN_SCENE points to floor2_run.tscn")
	_assert(menu._btn_play_floor3.text.contains("Floor 3") and ResourceLoader.exists(PlaytestMainMenu.FLOOR3_RUN_SCENE), "BtnPlayFloor3 leads to Floor 3")
	_assert((menu.get_node("%BtnPlayFloor4") as Button).text.contains("Floor 4") and ResourceLoader.exists(PlaytestMainMenu.FLOOR4_RUN_SCENE), "BtnPlayFloor4 leads to Floor 4")

	menu.queue_free()
	await _step_physics(1)

	if _failures.is_empty():
		print("=== ALL DEV TOOLS TESTS PASSED ===")
		quit(0)
	else:
		print("=== DEV TOOLS TESTS FAILED (%d) ===" % _failures.size())
		for msg in _failures:
			print("  FAIL: " + msg)
		quit(1)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] " + msg)
	else:
		print("  [FAIL] " + msg)
		_failures.append(msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		print("  [PASS] " + msg)
	else:
		var full := "%s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)]
		print("  [FAIL] " + full)
		_failures.append(full)
