extends SceneTree
## Headless integration test suite for Floor 1 Boss Fight: B1 — The Harvester
## inside `floor1_boss_fight.tscn` (with `room_boss_harvester.tscn` and `PlayerTank`).

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Floor 1 Boss Fight (The Harvester) Verification Suite ===")

	var scene: PackedScene = load("res://scenes/rooms/floor1_boss_fight.tscn")
	_assert(scene != null, "Loaded floor1_boss_fight.tscn")
	var arena := scene.instantiate() as HarvesterBossArenaController
	_assert(arena != null, "Instantiated HarvesterBossArenaController")

	var phase2_events: Array[bool] = []
	var completed_events: Array[bool] = []
	arena.phase2_hazards_activated.connect(func() -> void:
		phase2_events.append(true)
	)
	arena.boss_fight_completed.connect(func(_b: HarvesterBoss) -> void:
		completed_events.append(true)
	)

	root.add_child(arena)
	await _step_physics(4)

	var boss := arena.boss
	var player := arena.player
	_assert(boss != null, "HarvesterBoss spawned at BossSpawn")
	_assert(player != null, "PlayerTank found and placed at EntryPoint")
	_assert_eq(arena.heated_grates.size(), 4, "Wired all 4 Phase2HeatedGrates hazards")
	_assert(not arena.heated_grates[0].enabled, "Heated grates start disabled in Phase 1")
	_assert(not arena.elevator_unlocked, "Floor 2 elevator starts locked")

	var missiles_spawned: Array[HomingScrapMissile] = []
	var poise_breaks: Array[bool] = []
	boss.missile_launched.connect(func(m: HomingScrapMissile) -> void:
		missiles_spawned.append(m)
	)
	boss.poise_broken.connect(func() -> void:
		poise_breaks.append(true)
	)

	# 1. Verify all 12 Harvester_* animations exist
	var expected_clips: Array[StringName] = [
		&"Intro_Awaken",
		&"Idle",
		&"Move_TreadRoll",
		&"P1_CraneSweep_Windup",
		&"P1_CraneSweep_Slash",
		&"P1_MissileBarrage",
		&"P1_CrusherSlam",
		&"P2_Transition_OpenFurnace",
		&"P2_VacuumPull_Loop",
		&"P2_FurnaceSlam_Close",
		&"Stagger_Overheat",
		&"Death_PlantLiberation",
	]
	for clip in expected_clips:
		_assert(boss.anim_controller.has_clip(clip), "Has boss animation clip: " + String(clip))

	# 2. Intro_Awaken invulnerability -> Idle
	_assert_eq(boss.state_machine.get_current_state_name(), &"Intro_Awaken", "Starts in Intro_Awaken")
	_assert(boss.hurtbox.invulnerable, "Boss is invulnerable during Intro_Awaken")
	await _step_physics(125) # > 2.00s intro
	_assert(boss.state_machine.get_current_state_name() in [&"Idle", &"Move_TreadRoll", &"P1_MissileBarrage", &"P1_CraneSweep_Windup"], "Exits Intro_Awaken into active combat")
	_assert(not boss.hurtbox.invulnerable, "Boss becomes vulnerable after Intro_Awaken")

	# 3. Phase 1: Crane Sweep (Windup -> Slash)
	boss.state_machine.transition_to(&"P1_CraneSweep_Windup", {}, true)
	_assert(boss.crane_arc_decal.visible, "CraneArcDecal visible during P1_CraneSweep_Windup")
	await _step_physics(54) # 0.85s windup -> P1_CraneSweep_Slash
	_assert_eq(boss.state_machine.get_current_state_name(), &"P1_CraneSweep_Slash", "Transitions P1_CraneSweep_Windup -> P1_CraneSweep_Slash")
	_assert(not boss.crane_arc_decal.visible, "CraneArcDecal hides on slash")
	var saw_crane_hitbox := false
	for _i in range(36):
		await physics_frame
		if boss.crane_sweep_hitbox.is_active():
			saw_crane_hitbox = true
	_assert(saw_crane_hitbox, "CraneSweepHitbox3D activates during slash")
	_assert(not boss.crane_sweep_hitbox.is_active(), "CraneSweepHitbox3D deactivates after slash")

	# 4. Phase 1: Crusher Slam
	boss.state_machine.transition_to(&"P1_CrusherSlam", {}, true)
	var saw_crusher_hitbox := false
	for _i in range(62):
		await physics_frame
		if boss.crusher_slam_hitbox.is_active():
			saw_crusher_hitbox = true
	_assert(saw_crusher_hitbox, "CrusherSlamHitbox3D activates during P1_CrusherSlam")
	_assert(not boss.crusher_slam_hitbox.is_active(), "CrusherSlamHitbox3D deactivates after slam")

	# 5. Phase 1: Missile Barrage (spawns 4 homing missiles)
	missiles_spawned.clear()
	boss.state_machine.transition_to(&"P1_MissileBarrage", {}, true)
	await _step_physics(70) # 1.10s barrage
	_assert_eq(missiles_spawned.size(), 4, "P1_MissileBarrage spawns 4 HomingScrapMissiles")

	# 6. Poise Break -> Stagger_Overheat (1.20s exposed punish window)
	boss.state_machine.transition_to(&"Idle", {}, true)
	boss.hurtbox.receive_hit(HitData.create(30.0, HitData.HitStrength.HEAVY, 10.0, Vector3.FORWARD, player, 130.0, true))
	_assert_eq(poise_breaks.size(), 1, "Heavy poise damage emits poise_broken")
	_assert_eq(boss.state_machine.get_current_state_name(), &"Stagger_Overheat", "Poise break transitions to Stagger_Overheat")
	_assert(boss.health.damage_multiplier > 1.0, "Exposed vulnerability multiplier active during Stagger_Overheat")
	await _step_physics(76) # 1.20s overheat -> Idle
	_assert(is_equal_approx(boss.health.damage_multiplier, 1.0), "Damage multiplier resets after Stagger_Overheat")

	# 7. Phase 2 Shift (HP <= 50%) -> OpenFurnace -> VacuumPull_Loop -> FurnaceSlam_Close
	boss.state_machine.transition_to(&"Idle", {}, true)
	player.global_position = boss.global_position + Vector3(0, 0, 8.0)
	# Drop boss below 50% HP (max 420, currently ~390 -> deal 200 -> 190 <= 210)
	boss.hurtbox.receive_hit(HitData.create(200.0, HitData.HitStrength.MID, 4.0, Vector3.FORWARD, player, 10.0))
	_assert_eq(boss.state_machine.get_current_state_name(), &"P2_Transition_OpenFurnace", "Crossing 50% HP enters P2_Transition_OpenFurnace")
	_assert_eq(boss.current_phase, 2, "Boss switched to Phase 2")
	_assert_eq(phase2_events.size(), 1, "Phase 2 heated floor hazards activated")
	_assert(arena.heated_grates[0].enabled, "HeatedGrateHazard enabled in Phase 2")

	# Wait 1.40s transition -> P2_VacuumPull_Loop
	await _step_physics(90)
	_assert_eq(boss.state_machine.get_current_state_name(), &"P2_VacuumPull_Loop", "Transitions P2_Transition_OpenFurnace -> P2_VacuumPull_Loop")
	var dist_before_pull := boss.global_position.distance_to(player.global_position)
	await _step_physics(30)
	var dist_after_pull := boss.global_position.distance_to(player.global_position)
	_assert(dist_after_pull < dist_before_pull - 0.5, "P2_VacuumPull_Loop actively pulls player toward open furnace")

	# Wait for vacuum to finish -> P2_FurnaceSlam_Close
	var saw_furnace_slam := false
	var saw_furnace_hitbox := false
	for _i in range(140):
		await physics_frame
		if boss.state_machine.get_current_state_name() == &"P2_FurnaceSlam_Close":
			saw_furnace_slam = true
		if boss.furnace_ring_hitbox.is_active():
			saw_furnace_hitbox = true
			break
	_assert(saw_furnace_slam, "Transitions P2_VacuumPull_Loop -> P2_FurnaceSlam_Close")
	_assert(saw_furnace_hitbox, "FurnaceRingHitbox3D activates during P2_FurnaceSlam_Close")

	# 7b. Verify HomingScrapMissile descends to player chest height and actually damages PlayerTank!
	player.hurtbox.invulnerable = false
	player.health.current_health = player.health.max_health
	player.global_position = boss.global_position + Vector3(0.0, 0.0, 5.5)
	var hp_before_missile: float = player.health.current_health
	var live_missile := boss.spawn_homing_missile(1)
	_assert(live_missile != null, "Spawned live HomingScrapMissile for damage check")
	for _i in range(90):
		await _step_physics(1)
		if player.health.current_health < hp_before_missile:
			break
	_assert(player.health.current_health < hp_before_missile, "HomingScrapMissile actually damaged PlayerTank (%.1f -> %.1f)" % [hp_before_missile, player.health.current_health])

	# 7c. Verify Phase 2 HeatedGrateHazard damages PlayerTank when erupting!
	player.hurtbox.invulnerable = false
	var hp_before_grate: float = player.health.current_health
	var grate := arena.heated_grates[0]
	player.global_position = Vector3(grate.global_position.x, 0.0, grate.global_position.z)
	grate.set_enabled(true)
	grate._set_phase(HeatedGrateHazard.Phase.ERUPTING)
	await _step_physics(3)
	_assert(player.health.current_health < hp_before_grate, "HeatedGrateHazard actually damaged PlayerTank (%.1f -> %.1f)" % [hp_before_grate, player.health.current_health])

	# 7d. Verify Vacuum Pull VFX activates and spawns inward wind lines!
	boss.state_machine.transition_to(&"P2_VacuumPull_Loop", {}, true)
	await _step_physics(12)
	_assert(boss.vacuum_vfx != null and boss.vacuum_vfx.is_vacuum_active(), "HarvesterVacuumVFX active during P2_VacuumPull_Loop")
	var found_wind_vfx := false
	for child in arena.boss_room.get_children():
		if String(child.name).begins_with("VacuumWindLine") or String(child.name).begins_with("VacuumScrapDebris"):
			found_wind_vfx = true
			break
	_assert(found_wind_vfx, "Vacuum Pull spawned inward wind-lines / scrap debris VFX")

	# 8. Boss Defeat -> Death_PlantLiberation -> Shuts off grates & unlocks Floor 2 Elevator!
	boss.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 10.0, Vector3.FORWARD, player))
	await _step_physics(4)
	_assert_eq(boss.state_machine.get_current_state_name(), &"Death_PlantLiberation", "Lethal hit enters Death_PlantLiberation")
	_assert(not arena.heated_grates[0].enabled, "Heated grates shut off on boss death")
	_assert(boss.global_position.y >= -0.05, "Dead boss stays grounded on floor (y=%.3f)" % boss.global_position.y)

	await _step_physics(162) # 2.60s liberation -> elevator unlocks!
	_assert_eq(completed_events.size(), 1, "Emitted boss_fight_completed after Plant Liberation")
	_assert(arena.elevator_unlocked, "Floor 2 Elevator unlocked after Plant Liberation")
	_assert(arena.elevator_exit_door != null and arena.elevator_exit_door.is_unlocked, "Floor 2 Elevator exit trigger is unlocked")

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL HARVESTER BOSS FIGHT TESTS PASSED ===")
		quit(0)
	else:
		print("=== HARVESTER BOSS FIGHT TESTS FAILED (%d) ===" % _failures.size())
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
