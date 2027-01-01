extends SceneTree
## Run 2: which forms are unlocked when, three rooms with small fists, the captive in the glass, and the first real body.
## Parts can run on their own: -- locks | hub | rooms | free | fell | grow | menu

const HUB := "res://scenes/rooms/base_level.tscn"
const SAVE := "user://test_intro.cfg"

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(90.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("RESCUE: FAILED, still running after %d seconds" % seconds)
	quit(1)


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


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
	if is_instance_valid(scene):
		scene.queue_free()
	await _frames(4)


func _new_story() -> void:
	StoryState.path = SAVE
	StoryState.reset()
	IntroState.replaying = false
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = true
	IntroState.finish()


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	for part: String in ["locks", "hub", "rooms", "free", "fell", "grow", "menu"]:
		if parts.is_empty() or parts.has(part):
			print("--- " + part)
			_new_story()
			await call("_test_" + part)
			StoryState.reset()
	print("RESCUE: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _press_enter() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		root.push_input(event)
	await process_frame
	await process_frame


## Only those that landed: nobody can hit them in the air, and the wave counts them from there.
func _kill_all(run: RescueRun) -> void:
	for enemy: EnemyBase in run.wave_director.active_enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))


## Clears rooms and walks through gates until `run` stands in room `index` with nothing left to fight.
func _win_up_to(run: RescueRun, index: int) -> bool:
	run.hero.hurtbox.invulnerable = true
	for i in 60 * 45:
		await physics_frame
		if run.is_room_cleared():
			if run.current_room_index >= index:
				return true
			if i % 30 == 0 and not run.active_doors.is_empty():
				run.hero.global_position = run.active_doors[0].global_position + Vector3.UP * 0.1
				run.active_doors[0].interact(run.hero)
		elif i % 40 == 0:
			_kill_all(run)
			# The first wave waits for the player to move.
			run.hero.global_position += Vector3(0.0, 0.0, -0.9 if (i / 40) % 2 == 0 else 0.9)
	return false


func _test_locks() -> void:
	_check(PlayerForms.get_unlocked().is_empty() and PlayerForms.get_selected(0) == PlayerForms.SPROUT, "Before the rescue there is only the Sprout")
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	_check(PlayerForms.get_unlocked().is_empty(), "A beaten boss alone unlocks nothing")
	_new_story()
	IntroState.finish_rescue()
	_check(PlayerForms.get_unlocked() == [PlayerForms.STALKER] and PlayerForms.get_selected(0) == PlayerForms.STALKER, "The rescue unlocks the Bamboo Stalker, and only them")
	PlayerForms.select(0, PlayerForms.TANK)
	_check(PlayerForms.get_selected(0) == PlayerForms.STALKER, "A locked choice falls back")
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	_check(PlayerForms.is_unlocked(PlayerForms.TANK) and not PlayerForms.is_unlocked(PlayerForms.ROSE), "The Harvester unlocks the Tank")
	StoryState.record(StoryState.BOSS_BEATEN, &"conduit_centipede")
	_check(PlayerForms.get_unlocked().size() == 3, "The Conduit-Centipede unlocks the Rose")
	StoryState.save()
	StoryState.reset()
	_check(PlayerForms.get_unlocked().is_empty(), "Starting the story over locks them again")
	PlayerForms.story_locks = false
	_check(PlayerForms.get_unlocked().size() == 3, "Playtests have all of them")
	PlayerForms.story_locks = true
	var coop := root.get_node(^"CoopSessionManager")
	coop.get(&"slots")[1]["active"] = true
	_check(PlayerForms.get_unlocked().is_empty() and IntroState.needs_rescue(), "Co-op follows the same story locks and rescue flow")
	_check(PlayerForms.get_selected(0) == PlayerForms.SPROUT and PlayerForms.get_selected(1) == PlayerForms.SPROUT, "Both co-op players start as the Sprout")
	coop.call(&"reset_to_solo")
	PlayerForms.select(0, &"")
	PlayerForms.select(1, &"")


func _test_hub() -> void:
	var hub := await _open(HUB)
	await _frames(10)
	_check(PlayerForms.resolve_spawn(hub, ^"PlayerSpawn") is PlayerSprout, "Before the rescue the Sprout walks the hub")
	var tunnel := hub.find_child("SubterraneanExit", true, false) as BaseLevelExit
	_check(tunnel.next_scene_path == IntroState.RESCUE, "The tunnel leads to the rescue")
	_check(get_nodes_in_group(&"form_pedestals").all(func(p: FormPedestal) -> bool: return not p.visible), "No root rings yet")
	await _close(hub)
	IntroState.finish_rescue()
	hub = await _open(HUB)
	await _frames(10)
	var hero := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	_check(hero != null and hero.stats.form_id == PlayerForms.STALKER, "Afterwards the Stalker does")
	_check((hub.find_child("SubterraneanExit", true, false) as BaseLevelExit).next_scene_path.ends_with("floor1_run.tscn"), "The tunnel leads to Floor 1")
	for p: FormPedestal in get_nodes_in_group(&"form_pedestals"):
		_check(p.visible and p.monitoring == (p.form_id == PlayerForms.STALKER), "Ring of %s: %s" % [p.form_id, "open" if p.monitoring else "asleep"])
	for p: FormPedestal in get_nodes_in_group(&"form_pedestals"):
		if p.form_id == PlayerForms.TANK:
			hero.global_position = p.global_position
	await _frames(150)
	_check(PlayerForms.resolve_spawn(hub, ^"PlayerSpawn").stats.form_id == PlayerForms.STALKER, "A sleeping ring grows nothing")
	await _close(hub)


func _test_rooms() -> void:
	var run := await _open(IntroState.RESCUE) as RescueRun
	_check(run.hero != null and run.hero.stats.form_id == PlayerForms.SPROUT, "The Sprout goes up")
	_check(await _win_up_to(run, 1), "Room 1 can be cleared")
	run.hero.health.current_health = 10.0
	_check(run.room_reward == &"", "Rooms give no powers")
	_check(await _win_up_to(run, 2), "Room 2 can be cleared")
	_check(run.captive_room() == null, "The captive is not here yet")
	_check(run.hero.health.current_health > 30.0, "A cleared room heals (%d)" % run.hero.health.current_health)
	_check(await _win_up_to(run, 3), "Room 3 can be cleared")
	_check(run.captive_room() != null and not run.captive_room().pod.is_locked, "It holds the captive, and the glass can be broken now")
	_check(StoryState.count(&"rooms_cleared") == 0, "The rescue does not count as rooms of a floor")
	await _close(run)


func _test_free() -> void:
	var run := await _open(IntroState.RESCUE) as RescueRun
	run.hero.hurtbox.invulnerable = true
	run.current_room_index = 2
	run.load_room(run.room_pool.room_scenes[2])
	await _frames(10)
	var pod := run.captive_room().pod
	run.hero.global_position = pod.global_position + Vector3(0.0, 0.1, 2.1)
	run.hero.rotation.y = 0.0
	run.hero.input_controller.press_simulated_action(&"attack_light")
	await _frames(40)
	_check(not pod.is_broken and pod._hits == 0, "The glass holds while enemies are there")
	_check(await _win_up_to(run, 3), "The room can be won")
	run.hero.global_position = pod.global_position + Vector3(0.0, 0.1, 2.1)
	run.hero.rotation.y = 0.0
	for i in 12:
		if pod.is_broken:
			break
		run.hero.input_controller.press_simulated_action(&"attack_light")
		await _frames(24)
	_check(pod.is_broken, "Punches break it")
	_check(await _until(func() -> bool: return run.phase == RescueRun.Phase.FREEING, 30), "The captive's scene starts")
	_check(await _until(func() -> bool: return run.ui.story.is_open, 900), "They speak")
	for i in 400:
		if not run.ui.story.is_open:
			break
		await _press_enter()
	_check(await _until(func() -> bool: return run.phase == RescueRun.Phase.PIPE, 900), "Down the chute with the seed")
	_check(run._seed.visible and run._seed.get_parent() == run.pipe.seat, "The seed falls along")
	_check(not IntroState.is_rescued(), "Not saved before it is over")
	_check(await _until(func() -> bool: return IntroState.is_rescued(), 600), "Then the rescue is saved")
	_check(IntroState.arriving == IntroState.Arrival.RESCUED, "The hub knows who is coming")
	await _close(run)
	await _frames(10)
	if current_scene != null:
		await _close(current_scene)


func _test_fell() -> void:
	var run := await _open(IntroState.RESCUE) as RescueRun
	run.hero.hurtbox.invulnerable = false
	run.hero.health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))
	await _frames(10)
	_check(not run.ui.death_screen.visible and not paused, "No death screen")
	_check(await _until(func() -> bool: return IntroState.arriving == IntroState.Arrival.FELL, 900), "It comes back down to the tree")
	_check(not IntroState.is_rescued(), "Nothing is unlocked")
	await _close(run)
	await _frames(10)
	if current_scene != null:
		await _close(current_scene)
	IntroState.arriving = IntroState.Arrival.NONE
	run = await _open(IntroState.RESCUE) as RescueRun
	run.hero.hurtbox.invulnerable = false
	var before := run.hero.health.current_health
	run.hero.health.apply_damage(HitData.create(20.0, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, null))
	_check(before - run.hero.health.current_health < 19.0, "The second try hurts less (%.1f of 20)" % (before - run.hero.health.current_health))
	await _close(run)


func _test_grow() -> void:
	IntroState.finish_rescue()
	IntroState.arriving = IntroState.Arrival.RESCUED
	var hub := await _open(HUB)
	var ui := hub.get_node(^"GameUI") as GameUIController
	var arrival := hub.get_node(^"IntroArrival") as IntroArrival
	var done := [false]
	arrival.finished.connect(func() -> void: done[0] = true)
	await _until(func() -> bool: return arrival._camera != null, 600)
	_check(PlayerForms.resolve_spawn(hub, ^"PlayerSpawn") is PlayerSprout and arrival._seed != null, "The Sprout comes home with the seed")
	_check(await _until(func() -> bool: return ui.story.is_open, 1200), "The Mother Tree speaks")
	for i in 400:
		if not ui.story.is_open:
			break
		await _press_enter()
	_check(await _until(func() -> bool: return done[0], 1500), "The growing ends")
	var hero := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	_check(hero.stats.form_id == PlayerForms.STALKER and PlayerForms.get_selected(0) == PlayerForms.STALKER, "The Bamboo Stalker stands there")
	_check(hero.is_physics_processing() and not paused and ui.hud.visible and ui.hud._heavy_slot.visible, "With control and all attacks")
	hero.input_controller.set_simulated_move(Vector3.BACK)
	var from := hero.global_position
	await _frames(30)
	hero.input_controller.set_simulated_move(Vector3.ZERO)
	_check(hero.global_position.distance_to(from) > 0.8, "They can walk")
	_check((hub.find_child("SubterraneanExit", true, false) as BaseLevelExit).next_scene_path.ends_with("floor1_run.tscn"), "The rest of the game is open")
	await _close(hub)


func _test_menu() -> void:
	PlayerForms.story_locks = false # As when the game starts.
	var menu := await _open("res://scenes/temp_playtest/playtest_main_menu.tscn")
	_check(not (menu.get_node("%BtnRescue") as Button).disabled, "Run 2 has its own playtest button")
	_check((menu.find_children("*", "FormSelectButton", true, false)[0] as Button).disabled, "Nothing to switch before the rescue")
	await _close(menu)
	IntroState.finish_rescue()
	IntroState.replaying = true
	_check(not IntroState.is_rescued(), "Replaying starts without the forms")
	IntroState.replaying = false
	_check(IntroState.is_rescued(), "And loses nothing")
