extends SceneTree
## Rust: what adds it, when it turns into a Fault, what each Fault does, and what cleans it.

const RUN := preload("res://scenes/rooms/floor1_run.tscn")
const MIN_CHECKS := 24

var _failures: int = 0
var _checks: int = 0
var _run: RoomRunManager = null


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


func _run_tests() -> void:
	seed(8)
	_test_meter()
	PlayerForms.select(0, PlayerForms.TANK)
	_run = RUN.instantiate() as RoomRunManager
	_run.auto_change_scene_to_boss = false
	_run.room_pool = _run.room_pool.duplicate() as FloorRoomPool
	_run.room_pool.hideout_door_chance = 0.0
	_run.room_pool.chamber_scene_path = ""
	RunRust.add(50)
	root.add_child(_run)
	current_scene = _run
	await _wait(0.2)
	_check(RunRust.is_clean(), "A new run starts clean")
	await _test_risks()
	await _test_faults()
	_test_cleaning()
	RunRust.clear()
	_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_meter() -> void:
	print("--- Meter")
	RunRust.clear()
	_check(RunRust.add(35) == &"" and RunRust.add(35) == &"" and RunRust.level == 70, "Two risks are no Fault yet")
	var fault := RunRust.add(35)
	_check(RunRust.has(fault) and RunRust.level == 5, "The third one is, and what is left over stays")
	RunRust.add(100)
	RunRust.add(100)
	_check(RunRust.faults.size() == 3 and RunRust.INFO.keys().all(func(id: StringName) -> bool: return RunRust.has(id)), "Never the same Fault twice")
	_check(RunRust.add(300) == &"" and RunRust.level == RunRust.FULL, "With all three the meter just stays full")
	var newest := RunRust.faults.back() as StringName
	_check(RunRust.clean() != "" and not RunRust.has(newest) and RunRust.faults.size() == 2, "Cleaning removes the newest Fault")
	RunRust.clear()
	RunRust.add(70)
	_check(RunRust.clean() == "-50 RUST" and RunRust.level == 20, "Without a Fault it takes off 50")
	_check(RunRust.clean() == "-20 RUST" and RunRust.clean() == "", "Never below zero, and nothing to say when clean")


func _test_risks() -> void:
	print("--- Risks")
	_run.cages_this_floor = 1 # Placed by hand below.
	_run.force_win_current_room()
	await _wait(0.1)
	_run.active_doors[0].door_chosen.emit(_run.active_doors[0])
	await _wait(0.2)
	_check(RunRust.level == 0, "A calm door costs nothing")
	_run.force_win_current_room()
	await _wait(0.1)
	var gained := []
	_run.rust_gained.connect(func(amount: int, fault: StringName) -> void: gained.append([amount, fault]))
	var door := _run.active_doors[0]
	door.set_reward(&"thorn")
	door.set_danger(RoomDanger.PLATED)
	_check(RunRust.level == 0, "Looking at a danger door costs nothing")
	door.door_chosen.emit(door)
	await _wait(0.2)
	_check(RunRust.level == RunRust.DANGER_DOOR and gained == [[RunRust.DANGER_DOOR, &""]], "Entering it does")
	_run.load_room(_run.current_room_scene, false)
	_check(RunRust.level == RunRust.DANGER_DOOR, "The same room again does not")
	_run.force_win_current_room()
	await _wait(0.1)
	_run.place_cage()
	RunRust.add(RunRust.FULL - RunRust.DANGER_DOOR - 1)
	for i in SealedCage.HITS:
		_run.active_cage._hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.MID, 1.0, Vector3.FORWARD, _run.player))
	_check(gained.size() == 2 and gained[1][0] == RunRust.CAGE and RunRust.has(gained[1][1]), "So does a cage, and a full meter brings a Fault")
	_run.force_win_current_room()
	await _wait(0.2)


func _robots(encounter: RoomEncounterConfig) -> int:
	var total := 0
	for wave in encounter.waves:
		for entry in wave.entries:
			total += entry.min_count
	return total


func _test_faults() -> void:
	print("--- Faults")
	RunRust.clear()
	var plain := _run.current_encounter
	var before := _robots(plain)
	_check(RunRust.shape_encounter(plain) == plain, "No Alarm, no change")
	RunRust.faults.append(RunRust.ALARM)
	_check(_robots(RunRust.shape_encounter(plain)) == before + plain.waves.size() and _robots(plain) == before, "Alarm: one more robot in every wave, the shared encounter is left alone")
	RunRust.clear()

	_run.load_room(_run.current_room_scene, false)
	_run.wave_director.trigger_encounter_now()
	await _wait(4.0, func() -> bool: return _run.active_enemies.size() >= 2)
	_run.player.health.initialize(9999.0)
	_run.active_enemies[0].health.apply_damage(HitData.create(99999.0))
	await _wait(1.0)
	_check(_puddles().is_empty(), "No Leaks, no acid")
	RunRust.faults.append(RunRust.LEAKS)
	var robot := _run.active_enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.health.is_dead)[0] as EnemyBase
	var at := robot.global_position
	_run.player.global_position = at
	robot.health.apply_damage(HitData.create(99999.0))
	await _wait(0.3)
	_check(_puddles().is_empty(), "Leaks: there is time to step away")
	_check(await _wait(1.0, func() -> bool: return not _puddles().is_empty()) and _puddles()[0].global_position.distance_to(at) < 0.5, "Leaks: acid where the robot fell")
	_run.player.global_position = at
	_check(await _wait(1.5, func() -> bool: return _run.player.health.current_health < 9990.0), "Leaks: it burns the player")

	var dark := _run.find_children("*", "BlackoutOverlay", true, false)[0] as BlackoutOverlay
	_check(not dark._rect.visible, "No Blackout, no darkness")
	RunRust.faults.append(RunRust.BLACKOUT)
	await _wait(1.0)
	_check(dark._rect.visible and dark._strength > 0.85, "Blackout: it gets dark")
	_run.is_in_hideout = true
	await _wait(1.0)
	_check(not dark._rect.visible, "Blackout: the rats have light")
	_run.is_in_hideout = false


func _puddles() -> Array:
	return get_nodes_in_group(AcidMossPuddle.GROUP)


func _test_cleaning() -> void:
	print("--- Cleaning")
	RunRust.clear()
	RunPowers.scrap = 999
	var player := _run.player
	player.health.initialize(140.0)
	var tea := RatDeal.new()
	tea.kind = RatDeal.Kind.TEA
	_check(tea.blocked_reason(player) == "FULL HEALTH", "Clean and healthy: no tea")
	RunRust.faults.append(RunRust.LEAKS)
	_check(tea.blocked_reason(player) == "" and tea.take(player) and RunRust.faults.is_empty() and tea.thanks() == "LEAKS IS GONE", "Tea removes a Fault, also for a healthy player")
	RunRust.faults.append(RunRust.ALARM)
	(_run.get_node(^"GameUI") as GameUIController)._give_boss_scrap(null)
	_check(RunRust.is_clean(), "So does a beaten boss")
