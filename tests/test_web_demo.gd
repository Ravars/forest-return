extends SceneTree
## Verifies Floor 1 Web Demo behavior:
## - Title screen hides the Playtest button & drawer in web_demo mode (and shows them normally)
## - DevToolsOverlay hides & guards Floor 2/3 jump buttons in web_demo mode
## - HarvesterBossArenaController emits demo_exit_reached instead of loading Floor 2
## - GameUIController displays DemoCompleteScreen and wires Play Again / Hub / Main Menu

var _failed := 0


func _init() -> void:
	call_deferred(&"_run")


func _run() -> void:
	await _test_main_menu_playtest_visibility()
	await _test_dev_tools_floor_guards()
	await _test_harvester_demo_complete_flow()
	DemoMode.set_override_for_test(-1)
	if _failed > 0:
		push_error("test_web_demo: %d check(s) failed" % _failed)
		quit(1)
	else:
		print("test_web_demo: all checks passed")
		quit(0)


func _test_main_menu_playtest_visibility() -> void:
	var menu_scene := load("res://scenes/temp_playtest/playtest_main_menu.tscn") as PackedScene
	DemoMode.set_override_for_test(0)
	var full_menu := menu_scene.instantiate() as PlaytestMainMenu
	root.add_child(full_menu)
	await _frames(2)
	_check(full_menu.get_node(^"%BtnPlaytest").visible, "Full build shows Playtest button")
	full_menu.queue_free()
	await _frames(2)

	DemoMode.set_override_for_test(1)
	var demo_menu := menu_scene.instantiate() as PlaytestMainMenu
	root.add_child(demo_menu)
	await _frames(2)
	_check(not demo_menu.get_node(^"%BtnPlaytest").visible, "Web Demo hides Playtest button")
	_check(not demo_menu.get_node(^"%PlaytestPanel").visible, "Web Demo hides Playtest drawer")
	demo_menu.queue_free()
	await _frames(2)


func _test_dev_tools_floor_guards() -> void:
	var dt_scene := load("res://scenes/ui/dev_tools_overlay.tscn") as PackedScene
	DemoMode.set_override_for_test(1)
	var dt := dt_scene.instantiate() as DevToolsOverlay
	root.add_child(dt)
	await _frames(2)
	_check(not dt.get_node(^"Root/Panel/Margin/VBox/Buttons/BtnFloor2Scene").visible, "Web Demo hides DevTools Floor 2 button")
	_check(not dt.get_node(^"Root/Panel/Margin/VBox/Buttons/BtnFloor2Boss").visible, "Web Demo hides DevTools Floor 2 Boss button")
	_check(not dt.get_node(^"Root/Panel/Margin/VBox/Buttons/BtnFloor3Scene").visible, "Web Demo hides DevTools Floor 3 button")
	_check(not dt.get_node(^"Root/Panel/Margin/VBox/Buttons/BtnFloor3Boss").visible, "Web Demo hides DevTools Floor 3 Boss button")
	_check(not dt.get_node(^"Root/Panel/Margin/VBox/Buttons/BtnFloor4Scene").visible, "Web Demo hides DevTools Floor 4 button")
	_check(not dt.get_node(^"Root/Panel/Margin/VBox/Buttons/BtnFloor4Boss").visible, "Web Demo hides DevTools Floor 4 Boss button")

	var actions: Array[StringName] = []
	dt.action_executed.connect(func(a: StringName) -> void: actions.append(a))
	dt.load_floor2_scene()
	dt.load_floor2_boss()
	dt.load_floor3_scene()
	dt.load_floor3_boss()
	dt.load_floor4_scene()
	dt.load_floor4_boss()
	_check(actions.is_empty(), "Web Demo guards Floor 2/3/4 DevTools actions from firing")
	dt.queue_free()
	await _frames(2)


func _test_harvester_demo_complete_flow() -> void:
	DemoMode.set_override_for_test(1)
	var arena := (load("res://scenes/rooms/floor1_boss_fight.tscn") as PackedScene).instantiate() as HarvesterBossArenaController
	root.add_child(arena)
	await _frames(5)

	_check(arena.get_exit_prompt() == "BOARD ELEVATOR · FINISH DEMO", "Harvester exit prompt uses demo wording")
	var ui := arena.get_node_or_null(^"GameUI") as GameUIController
	_check(ui != null and ui.demo_complete_screen != null, "GameUIController creates DemoCompleteScreen")
	_check(ui != null and not ui.demo_complete_screen.visible, "DemoCompleteScreen starts hidden")

	var demo_exit_fired := [false]
	arena.demo_exit_reached.connect(func() -> void: demo_exit_fired[0] = true)
	arena._on_elevator_door_chosen(arena.elevator_exit_door)
	await _frames(2)

	_check(demo_exit_fired[0], "Boarding elevator emits demo_exit_reached in Web Demo")
	_check(ui != null and ui.demo_complete_screen.visible, "GameUIController opens DemoCompleteScreen on demo_exit_reached")
	_check(ui != null and not ui.hud.visible, "HUD hides when DemoCompleteScreen opens")
	_check(ui != null and not ui.pause_menu.may_open.call(), "Pause menu is blocked while DemoCompleteScreen is open")

	var play_again_count := [0]
	var hub_count := [0]
	var menu_count := [0]
	ui.demo_complete_screen.play_again_pressed.connect(func() -> void: play_again_count[0] += 1)
	ui.demo_complete_screen.return_to_tree_pressed.connect(func() -> void: hub_count[0] += 1)
	ui.demo_complete_screen.main_menu_pressed.connect(func() -> void: menu_count[0] += 1)
	# Disconnect scene-changing handlers before pressing buttons in headless test
	if ui.demo_complete_screen.play_again_pressed.is_connected(ui._on_play_again_pressed):
		ui.demo_complete_screen.play_again_pressed.disconnect(ui._on_play_again_pressed)
	if ui.demo_complete_screen.return_to_tree_pressed.is_connected(ui._on_return_to_tree_pressed):
		ui.demo_complete_screen.return_to_tree_pressed.disconnect(ui._on_return_to_tree_pressed)
	if ui.demo_complete_screen.main_menu_pressed.is_connected(ui._on_main_menu_pressed):
		ui.demo_complete_screen.main_menu_pressed.disconnect(ui._on_main_menu_pressed)
	ui.demo_complete_screen.btn_play_again.pressed.emit()
	ui.demo_complete_screen.btn_return_to_tree.pressed.emit()
	ui.demo_complete_screen.btn_main_menu.pressed.emit()
	_check(play_again_count[0] == 1 and hub_count[0] == 1 and menu_count[0] == 1, "DemoCompleteScreen buttons emit their signals")

	arena.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS: " + msg)
	else:
		_failed += 1
		push_error("  FAIL: " + msg)
