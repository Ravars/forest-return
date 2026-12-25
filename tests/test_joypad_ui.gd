extends SceneTree
## Every screen with nothing but a joypad: real button events, as the engine sends them. Joypad 1 too, because
## not every computer calls its only joypad 0.

const FLOOR1 := "res://scenes/rooms/floor1_run.tscn"

var _failures := 0
var _pad := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = _pad
		event.button_index = button
		event.pressed = down
		event.pressure = 1.0 if down else 0.0
		Input.parse_input_event(event)
		await _frames(3)


func _run() -> void:
	RunPowers.scrap = 99
	var run := (load(FLOOR1) as PackedScene).instantiate() as RoomRunManager
	root.add_child(run)
	current_scene = run
	await _frames(12)
	var ui := run.get_node(^"GameUI") as GameUIController
	for pad in 2:
		_pad = pad
		print("--- joypad %d" % pad)
		await _test_story(ui)
		await _test_powers(ui)
		await _test_rat(run, ui)
		await _test_pause(ui)
	_pad = 0
	await _test_no_leak(run, ui)
	run.queue_free()
	await _frames(3)
	var menu := (load("res://scenes/temp_playtest/playtest_main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frames(5)
	var pressed := [false]
	(menu.get_node("%BtnPlayBase") as Button).grab_focus()
	await _press(JOY_BUTTON_DPAD_DOWN)
	var focus := root.gui_get_focus_owner() as Button
	for connection: Dictionary in focus.pressed.get_connections():
		focus.pressed.disconnect(connection["callable"])
	focus.pressed.connect(func() -> void: pressed[0] = true)
	await _press(JOY_BUTTON_A)
	_check(pressed[0], "A presses the chosen button of the main menu")
	print("JOYPAD UI: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _speech() -> StoryBeat:
	var beat := StoryBeat.new()
	beat.script_text = "elder: One.\nelder: Two.\nelder: Three."
	return beat


func _test_story(ui: GameUIController) -> void:
	ui.story.play(_speech())
	await _frames(40)
	var screen := ui.story.screen
	await _press(JOY_BUTTON_A)
	await _press(JOY_BUTTON_A)
	_check(screen._index == 2, "A goes to the next message (%d)" % screen._index)
	_check(screen._hint.text.begins_with("A"), "The hint names the button")
	for i in 2:
		if ui.story.is_open:
			await _press(JOY_BUTTON_X)
	_check(not ui.story.is_open, "The attack button does too")
	ui.story.play(_speech())
	await _frames(40)
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(not ui.story.is_open and not paused, "B skips the rest")


func _test_powers(ui: GameUIController) -> void:
	RunPowers.clear_all()
	ui.rewards.open_reward({"id": &"thorn", "min_level": 1})
	await _frames(40)
	var cards := ui.rewards.screen._cards_container.get_children()
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == cards[1] and cards[1].is_highlighted, "Right moves to the second power")
	await _press(JOY_BUTTON_A)
	await _frames(4)
	_check(not ui.rewards.is_choosing and RunPowers.get_owned(0).size() == 1, "A takes it")


func _test_rat(run: RoomRunManager, ui: GameUIController) -> void:
	run.load_hideout_room(run.room_pool.hideout_room_scenes[0])
	await _frames(6)
	var rat: RatNpc = null
	for node: RatNpc in get_nodes_in_group(RatNpc.SERVICE_GROUP):
		if not node.is_queued_for_deletion() and node.service == RatNpc.Service.SHOP:
			rat = node
	var bought := [0]
	var count := func(_rat: RatNpc, _deal: RatDeal) -> void: bought[0] += 1
	ui.rat_services.deal_taken.connect(count)
	RunPowers.scrap = 999
	ui.rat_services.open(rat, CoopPlayerSpawner.get_all_players(run)[0])
	await _frames(35)
	var screen := ui.rat_services.screen
	var first := screen._selected_card
	await _press(JOY_BUTTON_DPAD_RIGHT)
	if screen._selected_card == first:
		await _press(JOY_BUTTON_DPAD_DOWN)
	_check(screen._selected_card != first, "The pad moves between the goods")
	await _press(JOY_BUTTON_A)
	await _frames(4)
	_check(bought[0] == 1, "A buys (%d)" % bought[0])
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(not ui.rat_services.is_open and not paused, "B leaves")
	ui.rat_services.deal_taken.disconnect(count)


func _test_pause(ui: GameUIController) -> void:
	await _press(JOY_BUTTON_START)
	_check(ui.pause_menu.visible, "Start opens the pause menu")
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_A)
	_check(ui.pause_menu.settings.visible, "A opens the settings")
	await _press(JOY_BUTTON_B)
	_check(ui.pause_menu.visible and not ui.pause_menu.settings.visible, "B goes back")
	await _press(JOY_BUTTON_B)
	_check(not ui.pause_menu.visible and not paused, "And closes the menu")


func _test_no_leak(run: RoomRunManager, ui: GameUIController) -> void:
	var player := CoopPlayerSpawner.get_all_players(run)[0]
	await _press(JOY_BUTTON_START)
	var dashed := [false]
	player.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void: dashed[0] = dashed[0] or String(to).begins_with("Dash"))
	await _press(JOY_BUTTON_B)
	await _frames(10)
	_check(not ui.pause_menu.visible and not dashed[0], "The press that closes a menu does not dash")
	await _press(JOY_BUTTON_B)
	await _frames(6)
	_check(dashed[0], "The next one does")
