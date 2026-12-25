extends SceneTree
## The first time a boss with a form inside falls, its seed is seen on its way to the Mother Tree; then the run
## goes on. Runs with --fixed-fps 60. `-- tank`, `-- rose` and `-- others` run one part.

const FIGHTS := {
	&"harvester": "res://scenes/rooms/floor1_boss_fight.tscn",
	&"conduit_centipede": "res://scenes/rooms/floor2_boss_fight.tscn",
}

var _failures := 0
var fight: Node3D
var ui: GameUIController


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


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	StoryState.path = "user://test_seed_%s.cfg" % ("all" if parts.is_empty() else parts[0])
	if parts.is_empty() or "tank" in parts:
		_new_story()
		await _first_time(&"harvester", PlayerForms.TANK, false)
	if parts.is_empty() or "rose" in parts:
		_new_story()
		StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
		await _first_time(&"conduit_centipede", PlayerForms.ROSE, true)
	if parts.is_empty() or "others" in parts:
		_new_story()
		StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
		_check(SeedFilm.form_inside(&"harvester") == &"", "Beaten before: no second film")
		_check(SeedFilm.form_inside(&"sovereign_glasshouse") == &"", "The Sovereign holds no form")
		await _without_film("Beaten before")
		StoryState.reset()
		PlayerForms.story_locks = false
		await _without_film("Everything open (Playtest)")
	StoryState.reset()
	DirAccess.remove_absolute(StoryState.path)
	print("SEED FILM: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _new_story() -> void:
	StoryState.reset()
	IntroState.finish()
	IntroState.finish_rescue()
	PlayerForms.story_locks = true


func _start(boss: StringName) -> void:
	RunPowers.start_new_run()
	fight = (load(FIGHTS[boss]) as PackedScene).instantiate() as Node3D
	for property: String in ["auto_change_scene_on_elevator", "auto_change_scene_on_lift"]:
		if property in fight:
			fight.set(property, false)
	root.add_child(fight)
	current_scene = fight
	await _frames(20)
	ui = fight.get_node(^"GameUI") as GameUIController
	(fight.get("player") as PlayerTank).hurtbox.invulnerable = true
	await _read_story(40)
	var hit := HitData.create(1.0e7, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, fight.get("player"))
	(fight.get("boss") as EnemyBase).health.apply_damage(hit)


## Closes every story screen that opens within that many frames.
func _read_story(count: int) -> void:
	for i in count:
		await _frames(1)
		if ui.story.is_open and ui.story.screen != null and ui.story.screen.visible:
			await _press(JOY_BUTTON_B)


func _press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _film() -> SeedFilm:
	for node in fight.get_children():
		if node is SeedFilm and not node.is_queued_for_deletion():
			return node as SeedFilm
	return null


func _doors_open() -> bool:
	return fight.find_children("*", "RoomExitDoor", true, false).all(func(door: RoomExitDoor) -> bool: return door.is_unlocked)


func _first_time(boss: StringName, form: StringName, skip: bool) -> void:
	print("--- first %s" % boss)
	_check(not PlayerForms.is_unlocked(form), "Not unlocked before")
	await _start(boss)
	var usual := root.get_camera_3d()
	for i in 90:
		await _read_story(10)
		if _film() != null:
			break
	var film := _film()
	_check(film != null and film.form == form, "The film of the right seed plays")
	if film == null:
		return
	_check(PlayerForms.is_unlocked(form), "The form is unlocked")
	_check(paused and not ui.hud.visible and not _doors_open(), "The run waits, and nobody left before it")
	if skip:
		await _press(JOY_BUTTON_A)
		await _frames(4)
		_check(paused, "It cannot be skipped by the last press of the fight")
		await _frames(90)
		await _press(JOY_BUTTON_A)
		await _frames(4)
		_check(not paused, "A skips it")
	else:
		var saw_pipe := false
		var saw_garden := false
		for i in 1500:
			await _frames(1)
			if not paused:
				break
			saw_pipe = saw_pipe or film.pipe.visible
			saw_garden = saw_garden or film.garden.visible
		_check(saw_pipe and saw_garden, "Down the pipe, and to the Mother Tree")
	_check(not paused and ui.hud.visible and root.get_camera_3d() == usual, "The run goes on where it was")
	var arena := fight.get("boss_room") as Node3D
	_check(arena.is_visible_in_tree() and _doors_open(), "The arena is back and its way out is open")
	await _frames(90)
	_check(_film() == null, "Nothing of the film stays")
	fight.queue_free()
	await _frames(4)


func _without_film(why: String) -> void:
	await _start(&"harvester")
	var played := false
	for i in 50:
		await _read_story(10)
		played = played or _film() != null
	_check(not played and _doors_open(), "%s: no film, and the way out is open" % why)
	fight.queue_free()
	await _frames(4)
