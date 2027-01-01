extends SceneTree
## Headless verification test for Floor 1 Rat Village Hideout discovery, golden door beacon,
## full health recovery, exit back to run, and non-counting toward the 5-room boss rule.

const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
var _failures: int = 0

func _init() -> void:
	call_deferred(&"_run_tests")

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] ", msg)
	else:
		_failures += 1
		push_error("  [FAIL] " + msg)
		print("  [FAIL] ", msg)

func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame

func _run_tests() -> void:
	print("=== Running Floor 1 Rat Village Hideout Verification Suite ===")

	var packed := load(FLOOR1_RUN_SCENE) as PackedScene
	_assert(packed != null, "Loaded floor1_run.tscn")
	var run := packed.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	# Duplicate pool so test can force 100% hideout door chance without mutating .tres
	run.room_pool = run.room_pool.duplicate() as FloorRoomPool
	_assert(run.room_pool.get_hideout_room_count() == 2, "Floor 1 pool has both Rat Hideout rooms (count=%d)" % run.room_pool.get_hideout_room_count())
	_assert(run.room_pool.hideout_door_chance > 0.0, "Floor 1 pool has positive hideout_door_chance (%.2f)" % run.room_pool.hideout_door_chance)
	run.room_pool.hideout_door_chance = 1.0
	run.room_pool.chamber_scene_path = ""

	root.add_child(run)
	await _step_physics(6)

	var tank := run.player as PlayerBase
	var ui := run.get_node_or_null(^"GameUI") as GameUIController
	_assert(run.current_room_index == 1, "Started on Floor 1 Room #1")

	# Injure player before clearing Room #1
	tank.hurtbox.receive_hit(HitData.create(80.0, HitData.HitStrength.MID, 3.0, Vector3.BACK, run))
	await _step_physics(2)
	var injured_hp := tank.health.current_health
	_assert(injured_hp < tank.health.max_health, "Player injured before hideout (%.1f / %.1f)" % [injured_hp, tank.health.max_health])

	# Clear Room #1 -> verify one door is Green (COMBAT_ROOM) and one is Golden (RAT_HIDEOUT)!
	run.force_win_current_room()
	await _step_physics(3)
	_assert(run.active_doors.size() >= 2, "Room #1 has 2 exit doors")
	var combat_door := run.active_doors[0]
	var hideout_door := run.active_doors[1]
	_assert(combat_door.destination == RoomExitDoor.DoorDestination.COMBAT_ROOM, "Left door is normal COMBAT_ROOM")
	_assert(hideout_door.destination == RoomExitDoor.DoorDestination.RAT_HIDEOUT, "Right door is golden RAT_HIDEOUT")
	_assert(combat_door._beacon_material.albedo_color == RoomExitDoor.COLOR_COMBAT_UNLOCKED, "Combat door beacon is Living Emerald Green")
	_assert(hideout_door._beacon_material.albedo_color == RoomExitDoor.COLOR_HIDEOUT_UNLOCKED, "Rat Hideout door beacon is distinct Warm Lantern Gold")
	_assert(hideout_door._beacon_material.albedo_color != combat_door._beacon_material.albedo_color, "Hideout door color differs from combat door color")

	# Enter the Golden Rat Hideout door!
	var hideout_signals := [0]
	run.hideout_entered.connect(func(_inst: Node3D) -> void:
		hideout_signals[0] += 1
	)
	hideout_door.door_chosen.emit(hideout_door)
	await _step_physics(6)

	_assert(hideout_signals[0] == 1, "Emitted hideout_entered signal")
	_assert(run.is_in_hideout, "RoomRunManager is_in_hideout == true")
	_assert(run.current_room_index == 1, "Rat Hideout did NOT increment current_room_index (still #1)")
	_assert(run.get_alive_enemy_count() == 0, "Zero enemies spawned inside Rat Hideout")
	_assert(is_equal_approx(tank.health.current_health, injured_hp), "Entering does not heal, the tea keeper does (%.1f / %.1f)" % [tank.health.current_health, tank.health.max_health])
	_assert(ui != null and ui.hud._room_label.text == "FL-01 · RAT HIDEOUT", "HUD displays FL-01 · RAT HIDEOUT (got=%s)" % (ui.hud._room_label.text if ui != null else "null"))
	_assert(run.active_doors.size() >= 1 and run.active_doors[0].is_unlocked, "Rat Hideout has an unlocked exit door to return to the run")

	# Exit the Rat Hideout back into the run -> must advance to Room #2 (still needs 5 total combat rooms!)
	run.active_doors[0].door_chosen.emit(run.active_doors[0])
	await _step_physics(6)
	_assert(not run.is_in_hideout, "Exited hideout cleanly (is_in_hideout == false)")
	_assert(run.current_room_index == 2, "Returning from Hideout advances to combat Room #2 (got=%d)" % run.current_room_index)

	# Clear Rooms 2, 3, 4 -> still not Boss; clear Room 5 -> Boss!
	var boss_requests: Array[String] = []
	run.boss_transition_requested.connect(func(p: String) -> void:
		boss_requests.append(p)
	)
	for rm in [2, 3, 4]:
		run.force_win_current_room()
		await _step_physics(2)
		_assert(not run.has_hideout_door_offered(), "Respects max_hideouts_per_floor=1 on Room #%d" % rm)
		run.active_doors[0].door_chosen.emit(run.active_doors[0])
		await _step_physics(5)
		_assert(boss_requests.is_empty(), "Did not trigger boss after Room #%d (even with hideout visit)" % rm)

	_assert(run.current_room_index == 5 and run.is_final_room_before_boss(), "Reached combat Room #5 (hideout did not count toward 5-room requirement)")
	run.force_win_current_room()
	await _step_physics(2)
	run.active_doors[0].door_chosen.emit(run.active_doors[0])
	await _step_physics(3)
	_assert(boss_requests.size() == 1, "Boss triggers after clearing 5 real combat rooms")

	# Also verify BOTH hideout scenes load directly with EntryPoint and unlocked exit door
	for idx in range(run.room_pool.hideout_room_scenes.size()):
		var h_scene := run.room_pool.hideout_room_scenes[idx]
		run.load_hideout_room(h_scene)
		await _step_physics(4)
		_assert(run.current_room_instance != null and run.active_doors.size() >= 1 and run.active_doors[0].is_unlocked, "Hideout scene #%d loaded with unlocked exit door" % (idx + 1))

	run.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== RAT HIDEOUT TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL RAT HIDEOUT TESTS PASSED ===")
		quit(0)
