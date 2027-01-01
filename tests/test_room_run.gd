extends SceneTree
## Headless integration test suite for Hades-style RoomRunManager & RoomExitDoor flow.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path forest-return --script res://tests/test_room_run.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Floor 1 Room Run Verification Suite ===")

	var run_scene: PackedScene = load("res://scenes/rooms/floor1_run.tscn")
	_assert(run_scene != null, "Loaded floor1_run.tscn")
	var manager := run_scene.instantiate() as RoomRunManager
	_assert(manager != null, "Instantiated RoomRunManager")

	var cleared_events: Array[int] = []
	var door_events: Array[StringName] = []
	manager.room_cleared.connect(func(idx: int) -> void:
		cleared_events.append(idx)
	)
	manager.door_selected.connect(func(door: RoomExitDoor, _next_idx: int) -> void:
		door_events.append(door.door_id)
	)

	# Hideout doors have their own suite; a random one here would not advance the room index.
	manager.room_pool = manager.room_pool.duplicate() as FloorRoomPool
	manager.room_pool.hideout_door_chance = 0.0
	manager.room_pool.chamber_scene_path = ""
	root.add_child(manager)
	await _step_physics(4)

	# 1. Verify initial random room loaded at EntryPoint, waiting for player movement, with locked doors
	_assert_eq(manager.current_room_index, 1, "Loaded room #1 on start")
	_assert(manager.current_room_instance != null, "Room #1 instance exists")
	_assert_eq(manager.active_enemies.size(), 0, "Zero enemies spawned before player starts moving")
	_assert(manager.active_doors.size() >= 2, "Created exit door triggers for room #1 (doors=%d)" % manager.active_doors.size())
	_assert(not manager.is_room_cleared(), "Room #1 starts uncleared")
	_assert(not manager.active_doors[0].is_unlocked, "Exit doors start locked during combat")

	var room1_scene := manager.current_room_scene
	var entry1 := manager.current_room_instance.get_node_or_null(^"InteriorSlots/EntryPoint") as Marker3D
	_assert(entry1 != null, "Room #1 has EntryPoint")
	_assert(manager.player.global_position.distance_to(entry1.global_position) < 0.5, "Player placed at Room #1 EntryPoint")

	# 2. Walking into a LOCKED door while waves are active MUST NOT transition rooms
	var locked_door := manager.active_doors[0]
	manager.player.global_position = locked_door.global_position
	await _step_physics(4)
	_assert_eq(manager.current_room_index, 1, "Locked door does not transition while encounter is active")
	_assert_eq(door_events.size(), 0, "No door_selected emitted while locked")

	# Move player back to center and clear all waves cleanly
	manager.player.global_position = entry1.global_position
	await _step_physics(2)

	# 3. Clear all waves -> room_cleared fires & all doors unlock!
	manager.force_win_current_room()
	await _step_physics(3)

	_assert(manager.is_room_cleared(), "Room #1 marked cleared after all waves finish")
	_assert_eq(cleared_events.size(), 1, "Emitted room_cleared signal")
	for door in manager.active_doors:
		_assert(door.is_unlocked, "Door %s unlocked after room clear" % String(door.door_id))

	# 4. Walk player into an UNLOCKED door -> must NOT auto-enter until player interacts!
	var chosen_door := manager.active_doors[1]
	manager.player.global_position = chosen_door.global_position
	await _step_physics(6)
	_assert_eq(door_events.size(), 0, "Walking into an unlocked door does NOT accidentally transition without interacting")
	_assert_eq(manager.current_room_index, 1, "Still in Room #1 until player interacts with the door")

	# Interact with the door -> moves directly to next random room (different scene!)
	chosen_door.interact(manager.player)
	await _step_physics(6)

	_assert_eq(door_events.size(), 1, "Emitted door_selected signal when entering unlocked door")
	_assert_eq(manager.current_room_index, 2, "Transitioned directly to room #2")
	_assert(manager.current_room_scene != room1_scene, "Room #2 picked a different random room than Room #1")
	_assert(not manager.is_room_cleared(), "Room #2 starts uncleared waiting for player movement")
	_assert_eq(manager.wave_director.state, RoomWaveDirector.DirectorState.WAITING_FOR_PLAYER_MOVE, "Room #2 waits for player movement before spawning Wave 1")
	_assert(not manager.active_doors[0].is_unlocked, "Room #2 doors start locked again")

	var entry2 := manager.current_room_instance.get_node_or_null(^"InteriorSlots/EntryPoint") as Marker3D
	_assert(entry2 != null, "Room #2 has EntryPoint")
	_assert(manager.player.global_position.distance_to(entry2.global_position) < 0.5, "Player placed at Room #2 EntryPoint")

	# ── Verify carried HP persists across floor -> boss scene transition ──
	manager.auto_change_scene_to_boss = false
	manager.current_room_index = manager.get_rooms_before_boss()
	var damaged_hp := maxf(12.0, manager.player.health.max_health * 0.4)
	manager.player.health.current_health = damaged_hp
	manager.advance_room_or_boss()
	manager.queue_free()
	await _step_physics(2)

	var boss_scene := load("res://scenes/rooms/floor1_boss_fight.tscn") as PackedScene
	var boss_arena := boss_scene.instantiate() as HarvesterBossArenaController
	root.add_child(boss_arena)
	await _step_physics(4)
	_assert(boss_arena.player != null, "Boss arena spawned player")
	if boss_arena.player != null:
		_assert(absf(boss_arena.player.health.current_health - damaged_hp) < 0.5,
			"Boss fight preserves carried HP from previous room (got %.1f, expected %.1f)" % [boss_arena.player.health.current_health, damaged_hp])
		_assert(boss_arena.player.health.current_health < boss_arena.player.health.max_health,
			"Boss fight does NOT reset player to max health")
	boss_arena.queue_free()
	await _step_physics(2)

	if _failures.is_empty():
		print("=== ALL ROOM RUN TESTS PASSED ===")
		quit(0)
	else:
		print("=== ROOM RUN TESTS FAILED (%d) ===" % _failures.size())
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
