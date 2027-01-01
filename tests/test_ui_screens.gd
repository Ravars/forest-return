extends SceneTree
## The pause menu, the settings, the run statistics and the reward cards.

const SETTINGS := "user://test_settings.cfg"

var _failures := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)
	await _frames(3)


func _run() -> void:
	GameSettings.path = SETTINGS
	RunPowers.start_new_run()
	var run := (load("res://scenes/rooms/floor1_run.tscn") as PackedScene).instantiate() as RoomRunManager
	root.add_child(run)
	await _frames(12)
	var ui := run.get_node("GameUI") as GameUIController
	var menu := ui.pause_menu

	print("--- run statistics")
	_check(RunStats.seconds > 0.0 and RunStats.kills == 0, "The clock runs and nothing is broken yet")
	RunPowers.find_scrap(10)
	RunPowers.find_seeds(3)
	_check(RunStats.scrap_found > 0 and RunStats.seeds_found == 3, "Finds are counted")

	print("--- pause")
	RunPowers.set_level(0, &"thornskin", 2)
	RunPowers.add_charm(0, &"whetstone")
	await _key(KEY_ESCAPE)
	_check(menu.visible and paused, "Esc stops the game")
	_check(menu._powers.get_child_count() == 2, "It lists the power and the charm (%d)" % menu._powers.get_child_count())
	var before := RunStats.seconds
	await _frames(10)
	_check(RunStats.seconds == before, "The clock waits")
	menu._btn_settings.pressed.emit()
	_check(menu.settings.visible and not menu._menu.visible, "Settings open")
	await _key(KEY_ESCAPE)
	_check(menu.visible and not menu.settings.visible, "Esc leaves the settings first")
	await _key(KEY_ESCAPE)
	_check(not menu.visible and not paused, "Then the menu")

	print("--- giving up asks first")
	var left := [0]
	ui.reload_on_return_to_tree = false
	ui.return_to_tree_requested.connect(func(_path: String) -> void: left[0] += 1)
	menu.open_menu()
	menu._btn_leave.pressed.emit()
	_check(left[0] == 0 and menu.visible, "One press only asks")
	menu._btn_leave.pressed.emit()
	_check(left[0] == 1 and not paused, "The second one leaves")
	_check(RunStats.scrap_found == 0, "A new run starts from nothing")

	print("--- settings")
	var sfx := AudioServer.get_bus_index(&"SFX")
	# The player's own volume was loaded before this test could look elsewhere; the mix is what it started from.
	var full: float = GameSettings._mixed[&"SFX"]
	menu.settings._sound.value = 1.0
	menu.settings._sound.value = 0.5
	_check(absf(AudioServer.get_bus_volume_db(sfx) - full - linear_to_db(0.5)) < 0.1, "The slider turns the sounds down")
	menu.settings.close()
	var file := ConfigFile.new()
	_check(file.load(SETTINGS) == OK and is_equal_approx(file.get_value("audio", "sound"), 0.5), "And it is remembered")
	menu.settings._sound.value = 1.0
	_check(absf(AudioServer.get_bus_volume_db(sfx) - full) < 0.1, "Full is the mix as it was made")

	print("--- rewards")
	ui.rewards.open_reward({"id": RunRewards.random_family(), "min_level": 1})
	await _frames(4)
	_check(not ui.hud.visible and not menu.open_menu(), "The choice hides the HUD and cannot be paused")
	await _key(KEY_2)
	_check(ui.rewards.is_choosing, "Keys are ignored at first")
	await create_timer(0.6).timeout
	await _key(KEY_2)
	await _frames(4)
	_check(not ui.rewards.is_choosing and ui.hud.visible and RunPowers.get_owned(0).size() == 1, "2 takes the second card")

	print("--- portraits")
	var without: Array[String] = []
	for folder in DirAccess.get_directories_at("res://scenes/enemies"):
		if UITokens.portrait(folder) == null:
			without.append(folder)
	_check(without.is_empty(), "Every enemy has one %s" % [without])

	DirAccess.remove_absolute(SETTINGS)
	print("UI SCREENS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
