extends SceneTree
## Talking to the rats with the on-screen buttons only. Every press is a real touch event at a screen position, and
## the buttons are switched on the way a tester does it: Config > SHOW MOBILE PREVIEW.
## `-- <folder>` also saves screenshots (needs a window).
## Run headless with --fixed-fps 60.

const FLOOR1 := preload("res://scenes/rooms/floor1_run.tscn")

var _failures: int = 0
var run: RoomRunManager
var tank: PlayerTank
var ui: GameUIController
var flow: RatServiceFlow
var pad: MobileControlsOverlay


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _shot(name: String) -> void:
	if OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], name])


func _touch(at: Vector2, down: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.pressed = down
	event.position = root.get_final_transform() * at
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(at: Vector2, finger: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _middle(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)


func _tap(control: Control) -> void:
	var at := _middle(control)
	_touch(at, true)
	await _frames(3)
	_touch(at, false)
	await _frames(3)


func _rat(service: RatNpc.Service) -> RatNpc:
	for node in get_nodes_in_group(RatNpc.SERVICE_GROUP):
		if (node as RatNpc).service == service and not node.is_queued_for_deletion():
			return node as RatNpc
	return null


func _stand_at(service: RatNpc.Service) -> void:
	var rat := _rat(service)
	tank.global_position = rat.global_position + rat.global_basis * Vector3(0.0, 0.05, -1.8)
	tank.velocity = Vector3.ZERO
	await _frames(12)


func _run() -> void:
	seed(11)
	run = FLOOR1.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	root.add_child(run)
	await _frames(6)
	tank = run.player as PlayerTank
	ui = run.get_node(^"GameUI") as GameUIController
	flow = ui.rat_services
	pad = ui.mobile_controls
	pad.set_controls_scale(1.0, false)
	RunPowers.scrap = 300
	RunPowers.seeds = 9
	tank.health.current_health = 60.0
	run.load_hideout_room(run.room_pool.hideout_room_scenes[0])
	await _frames(6)

	print("--- switching the preview on")
	var hp_before := ui.hud._bottom_left.get_global_rect()
	ui.pause_menu.open_menu()
	ui.pause_menu._btn_settings.pressed.emit()
	await _frames(3)
	await _tap(ui.pause_menu.settings._btn_preview)
	_check(pad.visible, "The settings show the touch controls")
	_check(ui.hud._bottom_left.get_global_rect() != hp_before and not ui.hud._bottom_left.get_global_rect().intersects(pad.joystick.get_global_rect()), "The health bar moves out from under the joystick")
	await _tap(ui.pause_menu.settings._btn_close)
	_check(not ui.pause_menu.settings.visible and ui.pause_menu.visible, "The settings close")
	await _tap(ui.pause_menu._btn_resume)
	_check(not ui.pause_menu.visible and not paused, "The game goes on")

	print("--- shop")
	await _stand_at(RatNpc.Service.SHOP)
	_check(ui.hud._context_pill.visible and ui.hud._context_pill.key_text == "TALK", "The prompt names the touch button (%s)" % ui.hud._context_pill.key_text)
	_check(pad.btn_attack.caption_text == "TALK", "The attack button says TALK (%s)" % pad.btn_attack.caption_text)
	await _shot("1_prompt")
	# The thumb comes up only after the screen has opened, as it does on a phone.
	_touch(_middle(pad.btn_attack), true)
	await _frames(3)
	_check(flow.is_open and paused, "Touching it opens the shop")
	_check(flow.is_open and flow.screen._touch, "The screen knows it is used by touch")
	_check(not pad.visible, "The touch controls make way for the screen")
	_touch(_middle(pad.btn_attack), false)
	await _frames(30)
	await _shot("2_shop")
	if flow.is_open:
		var screen := flow.screen
		var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		_check(view.encloses(screen._buy_button.get_global_rect()) and view.encloses(screen._back_button.get_global_rect()), "BUY and LEAVE are on the screen")
		_check(minf(screen._buy_button.size.y, screen._back_button.size.y) >= 64.0, "They are big enough for a thumb (%d px)" % minf(screen._buy_button.size.y, screen._back_button.size.y))
		var shown := screen._cards.filter(func(c: TradeOfferingCard) -> bool: return c.visible)
		var choice: TradeOfferingCard = null
		for card: TradeOfferingCard in shown:
			if card.affordable and card != screen._selected_card:
				choice = card
		var scrap := RunPowers.scrap
		await _tap(choice)
		_check(screen._selected_card == choice and RunPowers.scrap == scrap and flow.is_open, "Tapping a card only selects it")
		var cost := choice.scrap_cost
		await _tap(screen._buy_button)
		_check(cost > 0 and RunPowers.scrap == scrap - cost, "BUY buys that card (%d - %d = %d)" % [scrap, cost, RunPowers.scrap])
		await _tap(screen._back_button)
		await _frames(6)
	_check(not flow.is_open and not paused and pad.visible, "LEAVE closes it and the controls come back")
	_check(not pad.btn_attack.is_pressed, "The button is not stuck down")
	_check(tank.input_controller.touch_controls_active, "Touch still drives the player")

	print("--- first touch after the screen")
	_touch(_middle(pad.btn_attack), true)
	await _frames(3)
	_check(flow.is_open, "One touch is enough to talk again")
	_touch(_middle(pad.btn_attack), false)
	await _frames(30)
	if flow.is_open:
		await _tap(flow.screen._back_button)
		await _frames(6)

	print("--- the joystick held while a second finger talks")
	var stick := _middle(pad.joystick)
	_touch(stick, true, 1)
	_drag(stick + Vector2(0.0, 6.0), 1)
	await _frames(2)
	_drag(stick + Vector2(70.0, 0.0), 1)
	await _frames(1)
	_check(tank.input_controller.get_move_direction().length() > 0.5, "The joystick walks")
	_touch(_middle(pad.btn_attack), true, 2)
	await _frames(3)
	_check(flow.is_open, "The second finger opens the screen")
	_touch(stick + Vector2(70.0, 0.0), false, 1)
	_touch(_middle(pad.btn_attack), false, 2)
	await _frames(30)
	if flow.is_open:
		await _tap(flow.screen._back_button)
		await _frames(6)
	_check(tank.input_controller.get_move_direction() == Vector3.ZERO, "Nobody walks off by themselves afterwards")
	_touch(stick, true, 1)
	_drag(stick + Vector2(70.0, 0.0), 1)
	await _frames(1)
	_check(tank.input_controller.get_move_direction().length() > 0.5, "The joystick answers the next touch")
	_touch(stick + Vector2(70.0, 0.0), false, 1)
	await _frames(2)

	for service: RatNpc.Service in [RatNpc.Service.TRADE, RatNpc.Service.REST]:
		print("--- ", RatServiceFlow.INFO[service]["title"])
		tank.health.current_health = 60.0
		await _stand_at(service)
		await _tap(pad.btn_attack)
		await _frames(30)
		_check(flow.is_open, "Opens by touch")
		if not flow.is_open:
			continue
		await _shot("3_rest" if service == RatNpc.Service.REST else "3_trade")
		if service == RatNpc.Service.TRADE:
			await _tap(flow.screen._back_button)
		else:
			await _tap(flow.screen._buy_button)
			await _frames(110)
			_check(flow._deals.values().any(func(d: Array) -> bool: return d.all(func(x: RatDeal) -> bool: return x.used)), "Resting by touch works")
		await _frames(6)
		_check(not flow.is_open and pad.visible and not paused, "Closes again")

	print("--- away from the rats")
	tank.global_position = Vector3(0.0, 0.05, 40.0)
	await _frames(4)
	_check(pad.btn_attack.caption_text == "ATTACK" and not tank.input_controller.interact_ready, "The button is an attack again")
	_touch(_middle(pad.btn_attack), true)
	_check(tank.input_controller.is_buffered(&"attack_light") and not flow.is_open, "And attacks")
	_touch(_middle(pad.btn_attack), false)

	print("--- a reward pod, walked into with both thumbs down")
	run.load_hideout_room(run.room_pool.hideout_room_scenes[0])
	await _frames(6)
	ui.rewards.add_reward(RunRewards.random_family())
	await _frames(4)
	_touch(stick, true, 1)
	_drag(stick + Vector2(70.0, 0.0), 1)
	_touch(_middle(pad.btn_heavy), true, 2)
	var pod := get_first_node_in_group(&"reward_pod") as Node3D
	for _i in 120: # A new pod cannot be taken for a moment.
		if ui.rewards.is_choosing:
			break
		tank.global_position = pod.global_position
		await _frames(1)
	_check(ui.rewards.is_choosing and paused, "The choice opens")
	_touch(stick + Vector2(70.0, 0.0), false, 1)
	_touch(_middle(pad.btn_heavy), false, 2)
	await _frames(50)
	await _shot("4_reward")
	await _tap(ui.rewards.screen._cards_container.get_child(0) as Control)
	await _frames(6)
	_check(not ui.rewards.is_choosing and not paused, "Tapping a card takes it")
	_check(tank.input_controller.get_move_direction() == Vector3.ZERO and not tank.input_controller.is_action_held(&"attack_heavy"), "Nothing is still held down")
	tank.global_position = Vector3(0.0, 0.05, 40.0)
	await _frames(20)
	_touch(_middle(pad.btn_heavy), true)
	_check(pad.btn_heavy.is_pressed and tank.input_controller.is_buffered(&"attack_heavy"), "The next touch is heard")
	_touch(_middle(pad.btn_heavy), false)

	print("--- switching the preview off")
	ui.pause_menu.open_menu()
	ui.pause_menu._btn_settings.pressed.emit()
	await _frames(3)
	await _tap(ui.pause_menu.settings._btn_preview)
	ui.pause_menu.close_menu()
	_check(not pad.visible and ui.hud._bottom_left.get_global_rect() == hp_before, "The desktop layout comes back")
	await _stand_at(RatNpc.Service.SHOP)
	_check(ui.hud._context_pill.key_text == "E / ATTACK", "So does the keyboard prompt")

	print("MOBILE RATS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
