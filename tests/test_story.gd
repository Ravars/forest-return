extends SceneTree
## The story: counting, saving, picking beats, and telling one after a boss kills the player.

const SAVE := "user://test_story.cfg"
const BOSS_FIGHT := "res://scenes/rooms/floor1_boss_fight.tscn"
const M := StoryBeat.Moment

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(60.0)


## A script error would otherwise leave the test running forever.
func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("STORY: FAILED, still running after %d seconds" % seconds)
	quit(1)


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _seconds(time: float) -> void:
	await create_timer(time, true, false, true).timeout


func _open(path: String) -> Node:
	var scene := (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	await _frames(8)
	return scene


func _close(scene: Node) -> void:
	scene.queue_free()
	await _frames(3)


func _kill_player(source: Node = null) -> void:
	var player := get_first_node_in_group(&"player") as PlayerBase
	player.health.apply_damage(HitData.create(99999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, source))
	await _frames(2)


func _press(action_key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = action_key
		event.physical_keycode = action_key
		event.pressed = down
		root.push_input(event)
	await _frames(3)


func _run() -> void:
	print("--- tests stay away from the real story")
	_check(not StoryState.is_on(), "Off until a test sets its own save")
	StoryState.path = SAVE
	StoryState.reset()

	print("--- the beats in resources/story")
	_check(StoryCast.has(&"pup") and StoryCast.name_of(&"pup") == "Rat Pup", "StoryCast registers Rat Pup")
	var problems := StoryCatalog.find_problems()
	_check(StoryCatalog.all().size() >= 11 and problems.is_empty(), "%d beats without mistakes %s" % [StoryCatalog.all().size(), problems])

	print("--- counting and saving")
	StoryState.record(StoryState.DEATHS, &"harvester")
	StoryState.record(StoryState.DEATHS, &"harvester")
	StoryState.record(StoryState.DEATHS, &"weed_wacker")
	StoryState.mark_told(&"something")
	StoryState.load_save()
	_check(StoryState.count(StoryState.DEATHS) == 3 and StoryState.count(StoryState.DEATHS, &"harvester") == 2, "Counted in total and per killer, also after loading")
	_check(StoryState.was_told(&"something") and not StoryState.was_told(&"other"), "Told beats are remembered")
	StoryState.begin_run()
	_check(StoryState.count(StoryState.DEATHS, &"", true) == 0 and StoryState.count(StoryState.DEATHS) == 3, "A new run only clears the count of the run")
	var broken := FileAccess.open(SAVE, FileAccess.WRITE)
	broken.store_string("[story\nnot a save")
	broken.close()
	StoryState.load_save()
	_check(StoryState.count(StoryState.DEATHS) == 0 and FileAccess.file_exists(SAVE + ".broken"), "A broken save starts over and is kept aside")

	print("--- picking")
	StoryState.reset()
	StoryState.record(StoryState.DEATHS, &"weed_wacker")
	_check(_picked(M.DEATH, &"weed_wacker") == &"death_first", "The first death")
	StoryState.record(StoryState.BOSS_MET, &"harvester") # Nobody dies to a boss without meeting it.
	_check(_picked(M.DEATH, &"harvester") == &"death_harvester_1", "A boss of its own goes before a general one")
	StoryState.mark_told(&"death_harvester_1")
	StoryState.record(StoryState.DEATHS, &"harvester")
	_check(_picked(M.DEATH, &"harvester") == &"", "Told once, then nothing until the third time")
	StoryState.record(StoryState.DEATHS, &"harvester")
	StoryState.record(StoryState.DEATHS, &"harvester")
	_check(_picked(M.DEATH, &"harvester") == &"death_harvester_3", "The third death to the Harvester")
	var every := StoryCondition.new()
	every.test = StoryCondition.Test.EVERY
	every.amount = 2
	_check(every.is_met() and StoryState.count(StoryState.DEATHS) == 4, "Every second one: 4 fits")

	print("--- hub_pup_missing gating")
	StoryState.reset()
	StoryState.record(StoryState.BOSS_MET, &"harvester")
	StoryState.record(StoryState.RUNS)
	StoryState.record(StoryState.RUNS)
	_check(_picked(M.HUB, &"harvester") != &"hub_pup_missing", "hub_pup_missing dormant before 3 runs")
	StoryState.reset()
	for _r in 3:
		StoryState.record(StoryState.RUNS)
	_check(_picked(M.HUB, &"") != &"hub_pup_missing", "hub_pup_missing dormant before meeting Harvester")
	StoryState.record(StoryState.BOSS_MET, &"harvester")
	_check(_picked(M.HUB, &"harvester") == &"hub_pup_missing", "hub_pup_missing picks at runs >= 3 and boss_met harvester >= 1")
	StoryState.mark_told(&"hub_pup_rescued")
	_check(_picked(M.HUB, &"harvester") != &"hub_pup_missing", "hub_pup_missing skipped once hub_pup_rescued was told")
	StoryState.forget(&"hub_pup_rescued")
	StoryState.record(StoryState.RAT_PUP_RESCUED)
	_check(_picked(M.HUB, &"harvester") != &"hub_pup_missing", "hub_pup_missing skipped once rat_pup_rescued is recorded")

	print("--- killed by the boss")
	StoryState.reset()
	var fight := await _open(BOSS_FIGHT)
	var ui := fight.get_node(^"GameUI") as GameUIController
	_check(StoryState.count(StoryState.BOSS_MET, &"harvester") == 1, "Meeting the boss counts")
	await _kill_player()
	_check(StoryState.count(StoryState.DEATHS, &"harvester") == 1 and StoryState.last_killer == &"harvester", "Dying in its fight counts for the boss")
	_check(not ui.death_screen.visible, "The summary waits")
	await _seconds(1.8)
	_check(ui.story.is_open and paused and not ui.hud.visible, "The beat opens over the stopped game")
	_check(StoryState.was_told(&"death_harvester_1"), "And is marked as told")
	await _press(KEY_J)
	_check(ui.story.screen._index == 0 and not ui.story.screen._is_writing(), "One press finishes the sentence")
	await _press(KEY_J)
	_check(ui.story.screen._index == 1, "The next goes on")
	await _press(KEY_ESCAPE)
	_check(not ui.story.is_open and not paused and ui.death_screen.visible and not ui.hud.visible, "Esc skips the rest, then the summary shows")
	await _close(fight)

	print("--- the same death again")
	fight = await _open(BOSS_FIGHT)
	ui = fight.get_node(^"GameUI") as GameUIController
	await _kill_player()
	_check(ui.death_screen.visible and not ui.story.is_open, "Nothing new to tell: the summary comes at once")
	await _close(fight)

	print("--- beating the boss")
	fight = await _open(BOSS_FIGHT)
	ui = fight.get_node(^"GameUI") as GameUIController
	var boss := (fight as HarvesterBossArenaController).boss
	boss.plant_liberated.emit(boss)
	boss.plant_liberated.emit(boss)
	_check(StoryState.count(StoryState.BOSS_BEATEN, &"harvester") == 1, "Counted once, even when reported twice")
	await _seconds(2.9)
	_check(ui.story.is_open and StoryState.was_told(&"beaten_harvester_1"), "Its beat is told")
	await _close(fight)
	_check(not paused, "Leaving the scene in the middle does not leave the game stopped")

	print("--- a run, a room, a pause and the hub")
	StoryState.reset()
	var run := await _open("res://scenes/rooms/floor1_run.tscn") as RoomRunManager
	ui = run.get_node(^"GameUI") as GameUIController
	_check(StoryState.count(StoryState.RUNS) == 1, "The run is counted")
	run.force_win_current_room()
	await _frames(3)
	_check(StoryState.count(StoryState.ROOMS_CLEARED, &"FL-01") == 1, "So is the room")
	await _kill_player()
	ui.pause_menu.open_menu()
	await _seconds(1.8)
	_check(not ui.story.is_open, "A beat waits for the pause menu")
	ui.pause_menu.close_menu()
	await _seconds(0.3)
	_check(ui.story.is_open and StoryState.was_told(&"death_first"), "Then it opens")
	await _close(run)
	StoryState.last_killer = &"harvester"
	StoryState.mark_told(&"death_harvester_1")
	var hub := await _open("res://scenes/rooms/base_level.tscn")
	ui = hub.get_node(^"GameUI") as GameUIController
	await _seconds(1.2)
	_check(ui.story.is_open and StoryState.was_told(&"hub_after_harvester"), "The hub knows who ended the last run")
	await _close(hub)

	print("--- the DevConsole Story page")
	hub = await _open("res://scenes/rooms/base_level.tscn")
	var life := hub.get_node(^"HubLife") as HubLife
	var boot := root.get_node_or_null("DevBoot")
	_check(boot != null and boot.console != null, "DevBoot provides DevConsole")
	boot.console.open_page(&"story")
	await _frames(1)
	var story_page: Node = boot.console._pages[&"story"]
	_check(boot.console.is_open and story_page._list.get_child_count() == StoryCatalog.all().size() * 2, "Lists every beat")
	boot.console.close_console()

	print("--- mission presets & per-beat staging")
	var dev_presets := preload("res://scripts/story/story_dev_presets.gd")
	StoryState.set_count(StoryState.RUNS, 5)
	_check(StoryState.count(StoryState.RUNS) == 5, "StoryState.set_count sets plain fact")
	StoryState.set_count(StoryState.RUNS, 2)
	_check(StoryState.count(StoryState.RUNS) == 2, "StoryState.set_count lowers plain fact")
	StoryState.set_count(StoryState.BOSS_MET, 1, &"harvester")
	_check(StoryState.count(StoryState.BOSS_MET, &"harvester") == 1, "StoryState.set_count sets about-scoped fact")

	var all_staged := true
	for beat in StoryCatalog.all():
		dev_presets.stage_beat(beat)
		if not beat.what_is_missing().is_empty():
			all_staged = false
			print("    FAILED to stage %s: %s" % [beat.id, ", ".join(beat.what_is_missing())])
	_check(all_staged, "StoryDevPresets.stage_beat makes every beat in StoryCatalog READY")

	var pup := hub.get_node_or_null(^"Rats/Pup") as RatNpc
	var smith := hub.get_node_or_null(^"Rats/Blacksmith") as RatNpc
	var gardener := hub.get_node_or_null(^"Rats/Gardener") as RatNpc

	dev_presets.apply_preset(&"pup_ready")
	life.refresh_pup_and_pedestals()
	_check(_picked(StoryBeat.Moment.HUB, &"") == &"hub_pup_missing", "pup_ready preset makes hub_pup_missing pickable in Hub")
	dev_presets.apply_preset(&"pup_active")
	life.refresh_pup_and_pedestals()
	_check(pup != null and not pup.visible, "pup_active preset hides Pup live in Hub")

	dev_presets.apply_preset(&"blacksmith_ready")
	life.refresh_pup_and_pedestals()
	_check(_picked(StoryBeat.Moment.HUB, &"") == &"hub_blacksmith_missing", "blacksmith_ready preset makes hub_blacksmith_missing pickable in Hub")
	dev_presets.apply_preset(&"blacksmith_active")
	life.refresh_pup_and_pedestals()
	_check(smith != null and not smith.visible, "blacksmith_active preset hides Blacksmith live in Hub")

	dev_presets.apply_preset(&"gardener_ready")
	life.refresh_pup_and_pedestals()
	_check(_picked(StoryBeat.Moment.HUB, &"") == &"hub_gardener_missing", "gardener_ready preset makes hub_gardener_missing pickable in Hub")
	dev_presets.apply_preset(&"gardener_active")
	life.refresh_pup_and_pedestals()
	_check(gardener != null and not gardener.visible, "gardener_active preset hides Gardener live in Hub")

	dev_presets.apply_preset(&"all_rescued")
	life.refresh_pup_and_pedestals()
	_check(pup != null and pup.visible and smith != null and smith.visible and gardener != null and gardener.visible, "all_rescued preset restores all rescued Rats live in Hub")
	await _close(hub)

	for file: String in [SAVE, SAVE + ".broken"]:
		DirAccess.remove_absolute(file)
	print("STORY: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _picked(moment: StoryBeat.Moment, about: StringName) -> StringName:
	var beat := StoryCatalog.pick(moment, about)
	return beat.id if beat != null else &""
