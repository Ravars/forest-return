extends SceneTree
## Headless verification test for Floor 1 (5 rooms -> Boss) -> Floor 1 Boss -> Floor 2 Run.

const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR1_BOSS_SCENE := "res://scenes/rooms/floor1_boss_fight.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"
const FLOOR3_RUN_SCENE := "res://scenes/rooms/floor3_run.tscn"
const FLOOR3_BOSS_SCENE := "res://scenes/rooms/floor3_boss_fight.tscn"
const FLOOR4_RUN_SCENE := "res://scenes/rooms/floor4_run.tscn"
const FLOOR4_BOSS_SCENE := "res://scenes/rooms/floor4_boss_fight.tscn"

var _failures: int = 0


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("  [PASS] ", message)
	else:
		_failures += 1
		push_error("  [FAIL] " + message)
		print("  [FAIL] ", message)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _run_tests() -> void:
	print("=== Running Multi-Floor Progression (F1 5 Rooms -> Boss -> F2) Suite ===")

	# --- PART 1: Floor 1 requires 5 rooms before entering Floor 1 Boss ---
	var f1_packed := load(FLOOR1_RUN_SCENE) as PackedScene
	_assert(f1_packed != null, "Loaded floor1_run.tscn")
	var f1 := f1_packed.instantiate() as RoomRunManager
	f1.auto_change_scene_to_boss = false # Intercept signal in headless test
	root.add_child(f1)
	await _step_physics(6)

	var boss_requests: Array[String] = []
	f1.boss_transition_requested.connect(func(path: String) -> void:
		boss_requests.append(path)
	)

	_assert(f1.get_floor_code() == "FL-01", "Floor 1 floor_code is FL-01")
	_assert(f1.get_rooms_before_boss() == 5, "Floor 1 configured for 5 rooms before boss")

	# Clear Rooms 1..4 and walk through doors -> should stay on Floor 1
	for expected_room in range(1, 5):
		_assert(f1.current_room_index == expected_room, "On Floor 1 Room #%d" % expected_room)
		_assert(not f1.is_final_room_before_boss(), "Room #%d is not final room before boss" % expected_room)
		f1.force_win_current_room()
		await _step_physics(2)
		_assert(f1.active_doors.size() >= 1 and f1.active_doors[0].is_unlocked, "Room #%d exit door unlocked" % expected_room)
		f1.active_doors[0].door_chosen.emit(f1.active_doors[0])
		await _step_physics(5)
		_assert(boss_requests.is_empty(), "Did not trigger boss after Room #%d" % expected_room)

	# Room 5: final room before boss!
	_assert(f1.current_room_index == 5, "Reached Floor 1 Room #5")
	_assert(f1.is_final_room_before_boss(), "Room #5 flagged as final room before boss")
	f1.force_win_current_room()
	await _step_physics(3)

	var f1_ui := f1.get_node_or_null("GameUI") as GameUIController
	_assert(f1_ui != null and f1_ui.hud._context_pill.action_text.contains("BOSS"), "HUD prompts ENTER BOSS ARENA after Room #5")

	f1.active_doors[0].door_chosen.emit(f1.active_doors[0])
	await _step_physics(3)
	_assert(boss_requests.size() == 1, "Choosing Room #5 exit door requests boss transition")
	_assert(boss_requests.size() == 1 and boss_requests[0] == FLOOR1_BOSS_SCENE, "Boss transition targets floor1_boss_fight.tscn")

	f1.queue_free()
	await _step_physics(3)

	# --- PART 2: Floor 1 Boss defeat -> Elevator leads to Floor 2 ---
	var boss_packed := load(FLOOR1_BOSS_SCENE) as PackedScene
	_assert(boss_packed != null, "Loaded floor1_boss_fight.tscn")
	var boss_arena := boss_packed.instantiate() as HarvesterBossArenaController
	boss_arena.auto_change_scene_on_elevator = false # Intercept signal in headless test
	root.add_child(boss_arena)
	await _step_physics(8)

	_assert(boss_arena.next_floor_scene_path == FLOOR2_RUN_SCENE, "Floor 1 Boss elevator targets floor2_run.tscn")
	var elevator_entered := [false]
	boss_arena.elevator_exit_entered.connect(func() -> void:
		elevator_entered[0] = true
	)

	# Simulate killing the Harvester and completing plant liberation
	boss_arena.boss.hurtbox.invulnerable = false
	var lethal := HitData.create(9999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, boss_arena.player, 100.0, true)
	boss_arena.boss.hurtbox.receive_hit(lethal)
	boss_arena.boss.plant_liberated.emit(boss_arena.boss)
	await _step_physics(3)

	_assert(boss_arena.elevator_unlocked, "Floor 2 elevator unlocked after Harvester defeat")
	var boss_ui := boss_arena.get_node_or_null("GameUI") as GameUIController
	_assert(boss_ui != null and boss_ui.hud._context_pill.action_text.contains("FLOOR 2"), "HUD prompts BOARD FLOOR 2 ELEVATOR")

	boss_arena.elevator_exit_door.door_chosen.emit(boss_arena.elevator_exit_door)
	await _step_physics(2)
	_assert(elevator_entered[0], "Entering unlocked elevator emits elevator_exit_entered for Floor 2 transition")

	boss_arena.queue_free()
	await _step_physics(3)

	# --- PART 3: Floor 2 Playable Run (all 6 rooms + ceiling-drop waves + door transitions) ---
	var f2_packed := load(FLOOR2_RUN_SCENE) as PackedScene
	_assert(f2_packed != null, "Loaded floor2_run.tscn")
	var f2 := f2_packed.instantiate() as RoomRunManager
	root.add_child(f2)
	await _step_physics(6)

	_assert(f2.get_floor_code() == "FL-02", "Floor 2 floor_code is FL-02")
	_assert(f2.room_pool.room_scenes.size() == 6, "Floor 2 pool includes all 6 Floor 2 rooms")
	_assert(f2.room_pool.encounter_pool.size() >= 6, "Floor 2 pool has at least 6 multi-wave encounter presets")
	_assert(f2.current_room_index == 1, "Floor 2 started on Room #1")
	_assert(f2.active_doors.size() >= 1, "Floor 2 Room #1 has interactive Airlock exit door")
	_assert(not f2.active_doors[0].is_unlocked, "Floor 2 exit door starts locked")

	var f2_ui := f2.get_node_or_null("GameUI") as GameUIController
	_assert(f2_ui != null and f2_ui.hud._room_label.text == "FL-02 · RM 01", "Floor 2 HUD displays FL-02 · RM 01 (got=%s)" % (f2_ui.hud._room_label.text if f2_ui != null else "null"))

	# Move player to trigger Wave 1 on Floor 2
	f2.player.global_position += Vector3(0.0, 0.0, -2.0)
	await _step_physics(35)
	_assert(f2_ui.hud._room_label.text.begins_with("FL-02 · RM 01 · W1/"), "Floor 2 HUD updates to active wave (got=%s)" % f2_ui.hud._room_label.text)

	# Clear Room 1 and transition to Floor 2 Room 2
	var room1_scene := f2.current_room_scene
	f2.force_win_current_room()
	await _step_physics(2)
	_assert(f2.active_doors[0].is_unlocked, "Floor 2 Room #1 door unlocked after clear")
	f2.active_doors[0].door_chosen.emit(f2.active_doors[0])
	await _step_physics(6)

	_assert(f2.current_room_index == 2, "Transitioned to Floor 2 Room #2")
	_assert(f2.current_room_scene != room1_scene, "Floor 2 Room #2 picked a different random Floor 2 room")
	_assert(f2_ui.hud._room_label.text == "FL-02 · RM 02", "Floor 2 HUD displays FL-02 · RM 02")

	f2.queue_free()
	await _step_physics(2)

	# --- PART 4: Floor 2 Boss lift -> Floor 3 run (5 rooms) -> Grand Rotunda -> Mother Tree ---
	var centipede_arena := (load(FLOOR2_BOSS_SCENE) as PackedScene).instantiate() as ConduitCentipedeArenaController
	_assert(centipede_arena.next_floor_scene_path == FLOOR3_RUN_SCENE, "Floor 2 Boss lift targets floor3_run.tscn")
	centipede_arena.free()

	var f3 := (load(FLOOR3_RUN_SCENE) as PackedScene).instantiate() as RoomRunManager
	f3.auto_change_scene_to_boss = false
	root.add_child(f3)
	await _step_physics(6)
	var f3_requests: Array[String] = []
	f3.boss_transition_requested.connect(func(path: String) -> void: f3_requests.append(path))
	var f3_ui := f3.get_node("GameUI") as GameUIController
	_assert(f3_ui.hud._room_label.text == "FL-03 · RM 01", "Floor 3 HUD displays FL-03 · RM 01 (got=%s)" % f3_ui.hud._room_label.text)
	_assert(f3.room_pool.room_scenes.size() == 6 and f3.room_pool.encounter_pool.size() >= 6, "Floor 3 has 6 rooms and at least 6 encounters")
	for expected_room in range(1, 6):
		_assert(f3.current_room_index == expected_room and f3.current_encounter != null, "On Floor 3 Room #%d (%s)" % [expected_room, f3.current_encounter.encounter_name])
		f3.force_win_current_room()
		await _step_physics(3)
		if expected_room == 5:
			_assert(f3_ui.hud._context_pill.action_text.contains("ROTUNDA"), "HUD points to the rotunda after Room #5")
		f3.active_doors[0].door_chosen.emit(f3.active_doors[0])
		await _step_physics(5)
	_assert(f3_requests == ([FLOOR3_BOSS_SCENE] as Array[String]), "Room #5 leads to floor3_boss_fight.tscn")
	f3.queue_free()
	await _step_physics(3)

	var throne := (load(FLOOR3_BOSS_SCENE) as PackedScene).instantiate() as SovereignGlasshouseArenaController
	_assert(throne.next_scene_path == FLOOR4_RUN_SCENE, "Floor 3 Boss exit leads to floor4_run.tscn")
	throne.free()

	var oasis := (load(FLOOR4_BOSS_SCENE) as PackedScene).instantiate() as OasisEngineArenaController
	_assert(oasis.next_scene_path == GameUIController.BASE_HUB_SCENE, "Floor 4 Boss exit leads to base_level.tscn")
	oasis.free()

	if _failures > 0:
		print("=== FLOOR PROGRESSION TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL FLOOR PROGRESSION TESTS PASSED ===")
		quit(0)
