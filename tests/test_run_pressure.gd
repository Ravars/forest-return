extends SceneTree
## The Pressure Gauge: when it opens, what every valve does in a run, what it pays, that it is saved, its place in the
## hub, and the steam of Open Boiler with all four bosses.
## Run one part: -- rules|hub|floor1|floor2|floor3|floor4

const ARENA := preload("res://scenes/test/power_test_arena.tscn")
const HUB := "res://scenes/rooms/base_level.tscn"
const ROBOT := "res://scenes/enemies/weed_wacker/weed_wacker.tscn"
const BOSS_FIGHTS: Array[String] = ["floor1", "floor2", "floor3", "floor4"]
const MIN_CHECKS := 45

## Parts can run side by side, so each has its own saves.
var part: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
var SAVE := "user://test_pressure%s.cfg" % part
var STORY_SAVE := "user://test_pressure_story%s.cfg" % part
var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_run_tests.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", what)
	if not ok:
		_failures += 1


func _wait(seconds: float, done: Callable = Callable()) -> bool:
	var passed := 0.0
	while passed < seconds:
		await physics_frame
		passed += root.get_physics_process_delta_time()
		if done.is_valid() and done.call():
			return true
	return false


func _clean() -> void:
	for file: String in [SAVE, STORY_SAVE]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _open_all(level: int) -> void:
	for valve in RunPressure.ORDER:
		HubGarden.set_valve(valve, mini(level, RunPressure.most(valve)))
	RunPowers.revision += 1


func _run_tests() -> void:
	seed(5)
	HubGarden.path = SAVE
	StoryState.path = STORY_SAVE
	_clean()
	HubGarden.load_save()
	StoryState.load_save()
	if part == "" or part == "rules":
		_test_rules()
		_test_waves()
		await _test_player()
	StoryState.set_count(StoryState.BOSS_BEATEN, 1, RunPressure.LAST_BOSS)
	if part == "" or part == "hub":
		await _test_hub()
	for fight in BOSS_FIGHTS:
		if part == "" or part == fight:
			await _test_boss(fight)
	_clean()
	if part == "":
		_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_rules() -> void:
	print("--- Rules")
	_open_all(2)
	_check(not RunPressure.is_unlocked() and RunPressure.total() == 0, "No pressure before the first win")
	_open_all(0)
	_check(RunPressure.win([&"tank"]) == 0, "The first win has no pressure to pay for")
	StoryState.record(StoryState.BOSS_BEATEN, RunPressure.LAST_BOSS)
	_check(RunPressure.is_unlocked(), "Beating the last boss opens the gauge")
	RunPressure.turn(RunPressure.FAST)
	RunPressure.turn(RunPressure.FAST)
	_check(RunPressure.level(RunPressure.FAST) == 2, "Two presses open a valve to level 2")
	RunPressure.turn(RunPressure.FAST)
	_check(RunPressure.level(RunPressure.FAST) == 0, "A third shuts it")
	RunPressure.turn(RunPressure.CROWD)
	RunPressure.turn(RunPressure.HARD)
	_check(RunPressure.total() == 3, "Full Crew weighs 2, Heavy Hands 1")
	RunPowers.start_new_run()
	_check(RunPowers.find_scrap(100) == 115, "3 pressure: +15% scrap")
	_check(RunPressure.win([&"tank", &"rose"]) == 30 and RunPowers.seeds == 30, "Winning pays 5 seeds a level, for each form")
	_check(RunPressure.win([&"tank"]) == 0, "The same pressure pays a form once")
	RunPressure.turn(RunPressure.LEAN)
	_check(RunPressure.win([&"tank"]) == 5, "One more level pays only that level")
	HubGarden.load_save()
	_check(RunPressure.total() == 4 and HubGarden.best_pressure(&"tank") == 4 and HubGarden.best_pressure(&"rose") == 3, "Valves and wins are saved")
	_open_all(0)
	RunPressure.win([&"tank"])
	_check(HubGarden.best_pressure(&"tank") == 4, "An easier win does not lower the record")
	print("--- Shift clock")
	RunPressure.start_floor()
	_check(RunPressure.tick(9999.0) == 0 and RunPressure.floor_seconds == 0.0, "No clock while the valve is shut")
	HubGarden.set_valve(RunPressure.SHIFT, 2)
	_check(RunPressure.tick(350.0) == 0 and RunPressure.shift_left() == 10.0, "Six minutes at level 2")
	_check(RunPressure.tick(11.0) == RunPressure.SHIFT_RUST, "Rust comes when they are over")
	_check(RunPressure.tick(1.0) == 0 and RunPressure.tick(12.0) == RunPressure.SHIFT_RUST, "And again every 12 seconds")
	RunPressure.start_floor()
	_check(RunPressure.tick(1.0) == 0, "The next floor starts a new shift")
	RunRust.level = RunRust.FULL
	RunRust.faults.assign(RunRust.INFO.keys())
	_check(RunPressure.tick(999.0) == 0, "No more rust once every Fault is there")
	RunRust.clear()


func _test_waves() -> void:
	print("--- Waves")
	_open_all(0)
	var wave := EnemyWaveConfig.new()
	var entry := EnemyWaveEntry.new()
	entry.min_count = 2
	entry.max_count = 2
	wave.entries = [entry]
	var encounter := RoomEncounterConfig.new()
	encounter.waves = [wave]
	_check(RunRust.shape_encounter(encounter) == encounter, "Waves stay as they are without the valve")
	HubGarden.set_valve(RunPressure.CROWD, 1)
	_check(RunRust.shape_encounter(encounter).waves[0].entries[0].max_count == 3, "Full Crew: one more")
	RunRust.faults.append(RunRust.ALARM)
	_check(RunRust.shape_encounter(encounter).waves[0].entries[0].max_count == 4, "With the Alarm on top: two more")
	_check(entry.max_count == 2, "The shared wave is not changed")
	RunRust.clear()


func _test_player() -> void:
	print("--- Player and robots")
	_open_all(0)
	RunPowers.start_new_run()
	var arena := ARENA.instantiate()
	root.add_child(arena)
	await _wait(0.5)
	var player := get_first_node_in_group(&"player") as PlayerBase
	_check(player != null, "The arena has a player")
	if player == null:
		return
	var hurt := func() -> float:
		player.health.current_health = player.health.max_health
		return player.health.apply_damage(HitData.create(10.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD))
	var heal := func() -> float:
		player.health.current_health = 20.0
		return player.health.heal(20.0)
	var normal_hurt: float = hurt.call()
	var normal_heal: float = heal.call()
	_open_all(2)
	await _wait(0.2)
	_check(is_equal_approx(hurt.call(), normal_hurt * 1.4), "Heavy Hands: 40% more damage")
	_check(is_equal_approx(heal.call(), normal_heal * 0.5), "Dry Sap: half the healing")
	var robot := (load(ROBOT) as PackedScene).instantiate() as EnemyBase
	arena.add_child(robot)
	var before := robot.stats
	RunPressure.shape_enemy(robot)
	_check(is_equal_approx(robot.stats.move_speed, before.move_speed * 1.24) and robot.movement.stats == robot.stats, "Hot Gears: 24% faster")
	_check(robot.stats != before, "The shared stats are not changed")
	_open_all(0)
	await _wait(0.2)
	_check(is_equal_approx(hurt.call(), normal_hurt) and is_equal_approx(heal.call(), normal_heal), "All back to normal with the valves shut")
	arena.queue_free()
	await _wait(0.2)


func _test_hub() -> void:
	print("--- Hub")
	_open_all(0)
	var hub := (load(HUB) as PackedScene).instantiate()
	root.add_child(hub)
	await _wait(0.6)
	var life := hub.find_children("*", "HubLife", true, false)[0] as HubLife
	_check(life.gauge != null and life.gauge.is_inside_tree(), "The gauge stands in the hub")
	var player := get_first_node_in_group(&"player") as PlayerBase
	var space := player.get_world_3d().direct_space_state
	var ball := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	ball.shape = shape
	ball.transform.origin = life.gauge.global_position + Vector3(0.0, 1.0, 1.3)
	ball.collision_mask = 1
	_check(space.intersect_shape(ball).is_empty(), "There is room to stand in front of it")
	var exit := hub.find_child("SubterraneanExit", true, false) as Node3D
	_check(exit.global_position.distance_to(life.gauge.global_position) > 3.0, "It does not block the way up")
	life.gauge.open(player)
	await create_timer(0.6, true).timeout
	var screen := life.gauge.screen
	_check(screen.visible and paused, "It opens the valves and pauses the hub")
	(screen._buttons[0] as Button).pressed.emit()
	(screen._buttons[5] as Button).pressed.emit()
	_check(RunPressure.total() == 3 and screen._total.text == "Pressure 3", "Pressing a valve turns it")
	_check("more than" in screen._pay.text or "seeds" in screen._pay.text, "It says what winning pays")
	screen._leave_button.pressed.emit()
	await create_timer(0.3, true).timeout
	_check(not screen.visible and not paused, "Leaving goes back to the hub")
	StoryState.set_count(StoryState.BOSS_BEATEN, 0, RunPressure.LAST_BOSS)
	life.refresh_gauge()
	await _wait(0.1)
	_check(life.gauge == null, "Without a win there is no gauge")
	StoryState.set_count(StoryState.BOSS_BEATEN, 1, RunPressure.LAST_BOSS)
	hub.queue_free()
	await _wait(0.3)


func _test_boss(fight: String) -> void:
	print("--- Boss of ", fight)
	_open_all(0)
	HubGarden.set_valve(RunPressure.BOILER, 1)
	RunPowers.start_new_run()
	var scene := (load("res://scenes/rooms/%s_boss_fight.tscn" % fight) as PackedScene).instantiate()
	root.add_child(scene)
	var arena := (scene if scene is BossArenaController else scene.find_children("*", "BossArenaController", true, false)[0]) as BossArenaController
	await _wait(3.0, func() -> bool: return arena.get_boss_node() != null and arena.get_boss_node().has_node(^"BossSteam"))
	var boss := arena.get_boss_node()
	var steam := boss.get_node_or_null(^"BossSteam") as BossSteam
	_check(steam != null, "The boss has steam")
	if steam != null:
		var player := get_first_node_in_group(&"player") as PlayerBase
		var shown: Array[Vector3] = []
		steam.blast_shown.connect(func(at: Vector3) -> void: shown.append(at))
		boss.state_machine.process_mode = Node.PROCESS_MODE_DISABLED
		for pattern in 3:
			steam._pattern = pattern
			steam._wait = 0.0
			shown.clear()
			await _wait(1.6)
			_check(shown.size() >= 2, "Pattern %d shows its blasts (%d)" % [pattern, shown.size()])
		await _wait(1.5)
		player.health.current_health = player.health.max_health
		player.hurtbox.invulnerable = false
		await _wait(0.3)
		player._mercy_remaining = 0.0
		var was := player.health.current_health
		BossSteam._erupt(boss.get_parent(), player.global_position, boss)
		_check(player.health.current_health < was, "Steam hurts whoever stands in it")
	scene.queue_free()
	await _wait(0.4)
