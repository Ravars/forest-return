extends SceneTree
## Headless verification test for DevToolsOverlay actions across Floor1Run and Floor1BossFight.

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running DevToolsOverlay Verification Suite ===")

	# --- 1. Floor 1 Run ---
	var run_root := (load("res://scenes/rooms/floor1_run.tscn") as PackedScene).instantiate() as RoomRunManager
	root.add_child(run_root)
	await _step_physics(4)

	var dev := run_root.get_node_or_null(^"GameUI/DevToolsOverlay") as DevToolsOverlay
	_assert(dev != null, "DevToolsOverlay present in Floor1Run")
	_assert(not dev.is_open, "DevTools starts closed")

	# Toggle open/close
	dev.toggle()
	_assert(dev.is_open and dev._panel.visible, "toggle() opens DevTools panel")

	# Heal Player
	var tank := run_root.player as PlayerBase
	tank.hurtbox.receive_hit(HitData.create(50.0, HitData.HitStrength.MID, 3.0, Vector3.BACK, run_root))
	await _step_physics(1)
	_assert(tank.health.current_health < tank.health.max_health, "Player took damage before Heal test")
	dev.heal_player()
	_assert(is_equal_approx(tank.health.current_health, tank.health.max_health), "heal_player() restores full HP")

	# Win Level -> cancels remaining waves and unlocks doors immediately
	dev.win_level()
	await _step_physics(3)
	_assert(run_root.is_room_cleared(), "win_level() clears all waves and unlocks doors")

	# Reroll Current Room -> picks a different room WITHOUT changing current_room_index!
	var prev_room := run_root.current_room_scene
	dev.reroll_current_room()
	await _step_physics(4)
	_assert_eq(run_root.current_room_index, 1, "reroll_current_room() keeps room index at #1")
	_assert(run_root.current_room_scene != prev_room, "reroll_current_room() picks a different room")

	# Next Room / Boss (5-Room Rule) -> advances 1->2->3->4->5, then triggers Boss Fight on Room #5!
	run_root.auto_change_scene_to_boss = false
	var boss_requests: Array[String] = []
	run_root.boss_transition_requested.connect(func(p: String) -> void:
		boss_requests.append(p)
	)
	prev_room = run_root.current_room_scene
	dev.load_new_random_room()
	await _step_physics(4)
	_assert_eq(run_root.current_room_index, 2, "load_new_random_room() advances to room #2")
	_assert(run_root.current_room_scene != prev_room, "load_new_random_room() picks a different room")

	# Advance to Room #5 and verify next call requests Boss Fight
	dev.load_new_random_room() # -> #3
	await _step_physics(2)
	dev.load_new_random_room() # -> #4
	await _step_physics(2)
	dev.load_new_random_room() # -> #5
	await _step_physics(2)
	_assert_eq(run_root.current_room_index, 5, "Reached room #5 via DevTools")
	_assert(boss_requests.is_empty(), "Did not jump to boss before clearing room #5")
	dev.load_new_random_room() # On Room #5 -> triggers Boss!
	await _step_physics(2)
	_assert(boss_requests.size() == 1 and boss_requests[0] == DevToolsOverlay.FLOOR1_BOSS_SCENE, "load_new_random_room() on Room #5 follows 5-room rule and triggers Floor 1 Boss")

	# Trigger Wave 1, wait for at least 1 enemy to land, then test kill_all_enemies()
	run_root.wave_director.trigger_encounter_now()
	for _i in range(90):
		await physics_frame
		if run_root.active_enemies.size() >= 1:
			break
	var killed := dev.kill_all_enemies()
	await _step_physics(2)
	_assert(killed >= 1, "kill_all_enemies() killed landed enemies (%d)" % killed)

	# Lose Level / Kill Player
	dev.lose_level()
	await _step_physics(2)
	_assert(tank.health.is_dead, "lose_level() kills player")
	var ui := run_root.get_node(^"GameUI") as GameUIController
	_assert(ui.death_screen.visible, "lose_level() opens ReabsorbedSummaryScreen")

	run_root.queue_free()
	await _step_physics(2)

	# --- 2. Floor 1 Boss Fight ---
	var boss_root := (load("res://scenes/rooms/floor1_boss_fight.tscn") as PackedScene).instantiate() as HarvesterBossArenaController
	root.add_child(boss_root)
	await _step_physics(4)

	var boss_dev := boss_root.get_node_or_null(^"GameUI/DevToolsOverlay") as DevToolsOverlay
	_assert(boss_dev != null, "DevToolsOverlay present in Floor1BossFight")
	var boss_killed := boss_dev.kill_boss()
	await _step_physics(2)
	_assert(boss_killed, "kill_boss() returns true in boss fight")
	_assert(boss_root.boss.health.is_dead, "kill_boss() kills HarvesterBoss even during intro")

	boss_root.queue_free()
	await _step_physics(2)

	# --- 2b. Floor 4 Run (5-room rule -> Floor 4 Boss + F1 menu Floor 4 buttons) ---
	var f4_run := (load("res://scenes/rooms/floor4_run.tscn") as PackedScene).instantiate() as RoomRunManager
	f4_run.auto_change_scene_to_boss = false
	root.add_child(f4_run)
	await _step_physics(4)

	var f4_dev := f4_run.get_node_or_null(^"GameUI/DevToolsOverlay") as DevToolsOverlay
	_assert(f4_dev != null, "DevToolsOverlay present in Floor4Run")
	_assert(f4_dev.get_node_or_null(^"Root/Panel/Margin/VBox/Buttons/BtnFloor1Scene") != null, "DevTools has Floor 1 Run button")
	_assert(f4_dev.get_node_or_null(^"Root/Panel/Margin/VBox/Buttons/BtnFloor2Boss") != null, "DevTools has Floor 2 Boss button")
	_assert(f4_dev.get_node_or_null(^"Root/Panel/Margin/VBox/Buttons/BtnFloor4Scene") != null, "DevTools has Floor 4 Run button")
	_assert(f4_dev.get_node_or_null(^"Root/Panel/Margin/VBox/Buttons/BtnFloor4Boss") != null, "DevTools has Floor 4 Boss button")

	var f4_boss_requests: Array[String] = []
	f4_run.boss_transition_requested.connect(func(p: String) -> void:
		f4_boss_requests.append(p)
	)
	for _r in range(4):
		f4_dev.load_new_random_room()
		await _step_physics(2)
	_assert_eq(f4_run.current_room_index, 5, "Floor 4 reached room #5 via DevTools")
	_assert(f4_boss_requests.is_empty(), "Floor 4 did not jump to boss before room #5")
	f4_dev.load_new_random_room()
	await _step_physics(2)
	_assert(f4_boss_requests.size() == 1 and f4_boss_requests[0] == DevToolsOverlay.FLOOR4_BOSS_SCENE, "Floor 4 load_new_random_room() on Room #5 triggers Floor 4 Boss")

	f4_run.queue_free()
	await _step_physics(2)

	# --- 3. PlaytestMainMenu Floor 2 direct play button ---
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

	if _failures.is_empty():
		print("=== ALL DEV TOOLS TESTS PASSED ===")
		quit(0)
	else:
		print("=== DEV TOOLS TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  FAIL: ", f)
		quit(1)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _assert(cond: bool, label: String) -> void:
	if cond:
		print("  [PASS] ", label)
	else:
		print("  [FAIL] ", label)
		_failures.append(label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		print("  [PASS] ", label)
	else:
		var msg := "%s (expected=%s, actual=%s)" % [label, str(expected), str(actual)]
		print("  [FAIL] ", msg)
		_failures.append(msg)
