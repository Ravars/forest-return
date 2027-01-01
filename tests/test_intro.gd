extends SceneTree
## Run 1: the Sprout, an ambush nobody survives, the robot that takes out the trash, and waking up at the Mother Tree.
## Parts can run on their own: -- body | ambush | robot | arrival | menu

const RUN := "res://scenes/intro/intro_run.tscn"
const HUB := "res://scenes/rooms/base_level.tscn"
const SAVE := "user://test_intro.cfg"

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(100.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("INTRO: FAILED, still running after %d seconds" % seconds)
	quit(1)


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


## Waits for `test` to become true. False when it took longer than `limit` frames.
func _until(test: Callable, limit: int) -> bool:
	for i in limit:
		if test.call():
			return true
		await physics_frame
	return test.call()


func _open(path: String) -> Node:
	var scene := (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(4)
	return scene


func _close(scene: Node) -> void:
	scene.queue_free()
	await _frames(4)


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	for part: String in ["body", "ambush", "robot", "arrival", "menu"]:
		if parts.is_empty() or parts.has(part):
			print("--- " + part)
			await call("_test_" + part)
	print("INTRO: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_body() -> void:
	_check(not PlayerForms.ORDER.has(PlayerForms.SPROUT), "Nobody can pick the Sprout")
	var tank := load("res://resources/player/tank/tank_stats.tres") as PlayerStats
	var run := await _open(RUN) as IntroRun
	var sprout := run.player
	_check(sprout.stats.max_health < tank.max_health * 0.7, "The Sprout is frailer than the Tank")
	_check(sprout.heavy_attack == null and sprout.special_attack == null and sprout.dash_attack == null, "It only has punches")
	_check(not run.ui.hud._heavy_slot.visible and not run.ui.hud._special_slot.visible, "The HUD hides the attacks it lacks")
	_check(not run.ui.mobile_controls.btn_heavy.visible and not run.ui.mobile_controls.btn_special.visible, "So do the touch buttons")
	_check(await _until(func() -> bool: return run.phase == IntroRun.Phase.CORRIDOR, 400), "It wakes up and gets control")
	for action: StringName in [&"attack_heavy", &"special", &"attack_light", &"dash"]:
		sprout.input_controller.press_simulated_action(action)
		await _frames(50)
	_check(sprout.state_machine.get_current_state_name() == &"Idle_Combat", "Every button is safe to press")
	var start := sprout.global_position.x
	sprout.input_controller.set_simulated_move(Vector3.RIGHT)
	await _frames(240)
	_check(sprout.global_position.x > start + 4.0 and sprout.global_position.x < -21.0, "Crates block the corridor (x %.1f)" % sprout.global_position.x)
	for i in 30:
		sprout.input_controller.press_simulated_action(&"attack_light")
		await _frames(14)
	var broken := get_nodes_in_group(&"intro_barricade").filter(func(node: Node) -> bool: return not (node as BreakableProp).is_broken).size() < 3
	_check(broken, "Punches break them")
	var walk := func() -> bool:
		sprout.input_controller.set_simulated_move(Vector3(1.0, 0.0, 2.6 - sprout.global_position.z))
		return run.phase == IntroRun.Phase.AMBUSH
	_check(await _until(walk, 900), "The way into the ambush is clear (%s, %s)" % [sprout.global_position, sprout.state_machine.get_current_state_name()])
	await _frames(40)
	_check(not run._entry_gate.open, "The gate falls shut behind it")
	sprout.input_controller.set_simulated_move(Vector3.LEFT)
	await _frames(120)
	_check(sprout.global_position.x > -10.0, "There is no way back")
	await _close(run)
	var hub := await _open(HUB)
	var hero := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	_check(hero.stats.form_id == PlayerForms.TANK and (hub.get_node(^"GameUI") as GameUIController).hud._heavy_slot.visible, "Other visits to the hub are unchanged")
	await _close(hub)


func _test_ambush() -> void:
	var run := await _open(RUN) as IntroRun
	await _until(func() -> bool: return run.phase == IntroRun.Phase.CORRIDOR, 400)
	run.player.global_position = Vector3(-6.0, 0.1, 1.0)
	await _until(func() -> bool: return run.phase == IntroRun.Phase.AMBUSH, 60)
	# Somebody who is far better than the ambush expects: every enemy dies two seconds after it lands.
	var most := 0
	var ages := {}
	for i in 60 * 45:
		await physics_frame
		if run.phase != IntroRun.Phase.AMBUSH:
			break
		most = maxi(most, run._alive.size())
		if run.wave <= IntroRun.LAST_WINNABLE + 1:
			for enemy in run._alive:
				ages[enemy] = int(ages.get(enemy, 0)) + 1
				if ages[enemy] == 120:
					enemy.health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, run.player))
	_check(run.wave > IntroRun.LAST_WINNABLE + 1, "The first waves can be won (reached wave %d)" % run.wave)
	_check(run.phase >= IntroRun.Phase.FALLEN, "The endless part ends it")
	_check(most <= IntroRun.MOST_ENEMIES, "Never more than %d enemies (%d)" % [IntroRun.MOST_ENEMIES, most])
	_check(run.player.health.is_dead and not paused, "The Sprout is down and nothing paused the game")
	_check(not run.ui.death_screen.visible, "No death screen")
	await _close(run)


func _fall(run: IntroRun) -> void:
	await _until(func() -> bool: return run.phase == IntroRun.Phase.CORRIDOR, 400)
	run.player.global_position = Vector3(1.0, 0.1, 0.0)
	await _until(func() -> bool: return run.phase == IntroRun.Phase.AMBUSH, 60)
	run.player.hurtbox.invulnerable = false
	run.player.health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))


func _test_robot() -> void:
	StoryState.path = SAVE
	StoryState.reset()
	_check(not IntroState.is_seen(), "A new story starts without the intro seen")
	var run := await _open(RUN) as IntroRun
	await _fall(run)
	_check(StoryState.count(&"deaths") == 0, "The lesson is not counted as a death")
	_check(await _until(func() -> bool: return run.phase == IntroRun.Phase.ROBOT, 500), "The robot scene starts")
	var robot := run.robot
	var fed := [false]
	robot.chute_fed.connect(func() -> void: fed[0] = true)
	var body := run._body
	var lay := body.global_position
	_check(await _until(func() -> bool: return body.get_parent() == robot.model, 1200), "It picks the body up")
	_check(body.global_position.distance_to(lay) < 0.03, "The body does not jump when it is taken (%.3f m)" % body.global_position.distance_to(lay))
	_check(await _until(func() -> bool: return fed[0], 700), "It feeds the chute")
	var to_chute := run._chute.global_position - robot.global_position
	_check(absf(-to_chute.x - CleanupRobot.CHUTE_LEFT) < 0.06 and absf(-to_chute.z - CleanupRobot.CHUTE_AHEAD) < 0.06, "It stands exactly in front of the opening (%.2f, %.2f)" % [-to_chute.x, -to_chute.z])
	_check(await _until(func() -> bool: return run.phase == IntroRun.Phase.PIPE, 400), "Then the fall down the pipe")
	# What follows is a scene change, which the arrival part tests from the other side.
	await _close(run)
	run = await _open(RUN) as IntroRun
	run.ui.return_to_tree_requested.emit(HUB)
	_check(IntroState.is_seen(), "Leaving from the pause menu counts as seen")
	await _close(run)
	StoryState.reset()


func _test_arrival() -> void:
	StoryState.path = SAVE
	StoryState.reset()
	IntroState.arriving = IntroState.Arrival.LESSON
	PlayerForms.story_locks = true
	var hub := await _open(HUB)
	var ui := hub.get_node(^"GameUI") as GameUIController
	var arrival := hub.get_node(^"IntroArrival") as IntroArrival
	var done := [false]
	arrival.finished.connect(func() -> void: done[0] = true)
	await _until(func() -> bool: return arrival._camera != null, 600)
	var hero := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	_check(IntroState.arriving == IntroState.Arrival.NONE, "It happens once")
	_check(hero is PlayerSprout, "The Sprout arrives, not the Tank")
	_check(hero.global_position.y > 4.0 and not hero.is_physics_processing(), "It hangs above the compost, out of the player's hands")
	arrival._curtain.skip_pressed.emit()
	_check(await _until(func() -> bool: return ui.story.is_open, 1200), "Skipping goes to the Mother Tree's words")
	for i in 600:
		if done[0]:
			break
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_ENTER
			event.physical_keycode = KEY_ENTER
			event.pressed = down
			root.push_input(event)
		await process_frame
		await process_frame
	_check(await _until(func() -> bool: return done[0], 200), "Then the player gets control")
	_check(not paused and hero.is_physics_processing() and ui.hud.visible, "Nothing stays locked")
	await _frames(20)
	hero.input_controller.set_simulated_move(Vector3.BACK)
	var from := hero.global_position
	await _frames(30)
	hero.input_controller.set_simulated_move(Vector3.ZERO)
	_check(hero.global_position.distance_to(from) > 0.8, "It can walk")
	for pedestal: FormPedestal in get_nodes_in_group(&"form_pedestals"):
		_check(not pedestal.visible and not pedestal.monitoring, "There is no %s to grow into yet" % pedestal.form_id)
	_check((hub.find_child("SubterraneanExit", true, false) as BaseLevelExit).next_scene_path == IntroState.RESCUE, "The tunnel leads to the captive")
	PlayerForms.story_locks = false
	await _close(hub)
	StoryState.reset()


func _test_menu() -> void:
	StoryState.path = SAVE
	StoryState.reset()
	var menu := await _open("res://scenes/temp_playtest/playtest_main_menu.tscn")
	_check(not IntroState.is_seen() and not (menu.get_node("%BtnIntro") as Button).disabled, "The intro is open to one player")
	IntroState.finish()
	_check(IntroState.is_seen(), "Seen once is enough")
	StoryState.reset()
	_check(not IntroState.is_seen(), "Starting the story over brings it back")
	_check(ResourceLoader.exists(IntroState.SCENE) and ResourceLoader.exists(IntroState.HUB), "Its scenes exist")
	await _close(menu)
