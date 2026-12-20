extends SceneTree
## Headless verification suite for multi-wave ceiling-drop enemy spawning.
## Verifies:
## 1. Zero enemies spawn while player stands still at EntryPoint.
## 2. Moving player triggers Wave 1 with telegraph VFX and staggered ceiling drops.
## 3. Clearing Wave 1 does NOT unlock doors — advances to Wave 2..N.
## 4. Clearing the final wave unlocks exit doors.

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Multi-Wave Ceiling-Drop Spawning Verification Suite ===")

	var run_root := (load("res://scenes/rooms/floor1_run.tscn") as PackedScene).instantiate() as RoomRunManager
	_assert(run_root != null, "Loaded floor1_run.tscn")

	# Use a deterministic fast 2-wave RoomEncounterConfig for crisp headless timing.
	var enc := RoomEncounterConfig.new()
	enc.encounter_name = "Test 2-Wave Drop"
	enc.player_move_trigger_distance = 0.75

	var comp_scene: PackedScene = load("res://scenes/enemies/compactor/compactor.tscn")
	var ww_scene: PackedScene = load("res://scenes/enemies/weed_wacker/weed_wacker.tscn")

	var e1 := EnemyWaveEntry.new()
	e1.enemy_scene = comp_scene
	e1.min_count = 2
	e1.max_count = 2
	e1.stagger_delay = 0.12
	e1.telegraph_duration = 0.22
	e1.drop_height = 10.0
	e1.drop_duration = 0.18
	var w1 := EnemyWaveConfig.new()
	w1.wave_name = "Wave 1"
	w1.entries = [e1]
	w1.delay_before_wave = 0.1

	var e2 := EnemyWaveEntry.new()
	e2.enemy_scene = ww_scene
	e2.min_count = 1
	e2.max_count = 1
	e2.stagger_delay = 0.1
	e2.telegraph_duration = 0.22
	e2.drop_height = 11.0
	e2.drop_duration = 0.18
	var w2 := EnemyWaveConfig.new()
	w2.wave_name = "Wave 2"
	w2.entries = [e2]
	w2.delay_before_wave = 0.2

	enc.waves = [w1, w2]

	# Override pool's encounter_pool with our deterministic 2-wave encounter
	var test_pool := run_root.room_pool.duplicate() as FloorRoomPool
	test_pool.encounter_pool = [enc]
	run_root.room_pool = test_pool

	var waves_started: Array[int] = []
	var waves_cleared: Array[int] = []
	var room_cleared_events: Array[int] = []
	run_root.wave_started.connect(func(w: int, _t: int) -> void:
		waves_started.append(w)
	)
	run_root.wave_cleared.connect(func(w: int, _t: int) -> void:
		waves_cleared.append(w)
	)
	run_root.room_cleared.connect(func(idx: int) -> void:
		room_cleared_events.append(idx)
	)

	root.add_child(run_root)
	await _step_physics(10)

	# 1. Zero enemies while player stands still at EntryPoint
	_assert_eq(run_root.wave_director.state, RoomWaveDirector.DirectorState.WAITING_FOR_PLAYER_MOVE, "Director waits for player to move")
	_assert_eq(run_root.active_enemies.size(), 0, "Zero enemies spawned before player moves")
	_assert_eq(waves_started.size(), 0, "No wave started before player moves")
	_assert(not run_root.is_room_cleared(), "Room not cleared while waiting")

	# 2. Move player >= 0.75m -> triggers Wave 1 with telegraph VFX & ceiling drop!
	run_root.player.global_position += Vector3(0, 0, -1.2)
	await _step_physics(4)
	_assert_eq(waves_started.size(), 1, "Moving player triggers Wave 1")
	_assert_eq(waves_started[0], 1, "Started Wave 1 of 2")

	var saw_telegraph := false
	var saw_falling_from_ceiling := false
	var saw_impact_vfx := false
	for _i in range(70):
		await physics_frame
		for child in run_root.current_room_instance.get_children():
			if child.name.begins_with("CeilingDropTelegraph"):
				saw_telegraph = true
			elif child.name.begins_with("CeilingDropImpactVFX"):
				saw_impact_vfx = true
			elif child is EnemyBase and (child as EnemyBase).global_position.y > 2.5:
				saw_falling_from_ceiling = true
		if run_root.active_enemies.size() >= 2 and run_root.wave_director.spawner.get_active_drop_count() == 0:
			break

	_assert(saw_telegraph, "Spawned CeilingDropTelegraph VFX before enemy drop")
	_assert(saw_falling_from_ceiling, "Enemy visibly dropped from ceiling (y > 2.5m)")
	_assert(saw_impact_vfx, "Spawned CeilingDropImpactVFX on landing")
	_assert_eq(run_root.active_enemies.size(), 2, "All 2 Wave 1 enemies landed and activated")
	_assert(run_root.active_enemies[0].global_position.y < 0.25, "Landed enemy rests cleanly on floor")

	# 3. Kill all Wave 1 enemies -> Wave 1 clears, doors STAY LOCKED, Wave 2 starts!
	for enemy in run_root.active_enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, run_root.player))
	await _step_physics(4)
	_assert_eq(waves_cleared.size(), 1, "Wave 1 cleared signal emitted")
	_assert(not run_root.is_room_cleared(), "Doors stay locked after Wave 1 (Wave 2 still pending)")
	_assert(not run_root.active_doors[0].is_unlocked, "Exit door still locked between Wave 1 and Wave 2")

	# Wait for between-wave delay (0.2s) + Wave 2 drop (0.4s)
	for _i in range(60):
		await physics_frame
		if waves_started.size() >= 2 and run_root.active_enemies.size() >= 3 and run_root.wave_director.spawner.get_active_drop_count() == 0:
			break

	_assert_eq(waves_started.size(), 2, "Wave 2 started automatically after Wave 1 cleared")
	_assert_eq(run_root.active_enemies.size(), 3, "Wave 2 Weed-Wacker landed")

	# 4. Kill Wave 2 enemy -> Final wave clears & doors UNLOCK!
	for enemy in run_root.active_enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, run_root.player))
	await _step_physics(4)

	_assert_eq(waves_cleared.size(), 2, "Wave 2 cleared signal emitted")
	_assert(run_root.is_room_cleared(), "Room cleared after final wave")
	_assert_eq(room_cleared_events.size(), 1, "room_cleared signal emitted")
	_assert(run_root.active_doors[0].is_unlocked, "Exit doors unlocked after final wave")

	run_root.queue_free()

	if _failures.is_empty():
		print("=== ALL WAVE SPAWNING TESTS PASSED ===")
		quit(0)
	else:
		print("=== WAVE SPAWNING TESTS FAILED (%d) ===" % _failures.size())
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
