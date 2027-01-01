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
	_assert(player != null, "Player found and placed at EntryPoint")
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

	# 1. Model: every clip, breakable meshes, moving tracks
	var expected_clips: Array[StringName] = [
		&"Intro_Awaken", &"Idle", &"Move_TreadRoll", &"P1_CraneSweep_Windup", &"P1_CraneSweep_Slash",
		&"P1_CraneSweep_Reverse", &"P1_MissileBarrage", &"P1_CrusherSlam", &"Tread_Charge_Windup", &"Tread_Charge",
		&"Wall_Crash", &"Slag_Mortar", &"P2_Transition_OpenFurnace", &"P2_VacuumPull_Loop", &"P2_FurnaceSlam_Close",
		&"P2_FlameSweep_Windup", &"P2_FlameSweep", &"Vent_Winded", &"PartBreak_Recoil", &"Stagger_Overheat", &"Death_PlantLiberation",
	]
	for clip in expected_clips:
		_assert(boss.anim_controller.has_clip(clip), "Has boss animation clip: " + String(clip))
	for mesh_name: String in HarvesterBoss.PART_MESHES.values() + ["Track_L", "Track_R", "Furnace_Core"]:
		_assert(boss.model_root.find_child(mesh_name, true, false) is MeshInstance3D, "Model has mesh " + mesh_name)
	var data := boss.boss_data
	var sm := boss.state_machine

	# 2. Intro is invulnerable, then combat starts
	_assert_eq(sm.get_current_state_name(), &"Intro_Awaken", "Starts in Intro_Awaken")
	_assert(boss.hurtbox.invulnerable, "Boss is invulnerable during Intro_Awaken")
	await _wait_until(func() -> bool: return sm.get_current_state_name() != &"Intro_Awaken", 200)
	_assert(sm.get_current_state_name() != &"Intro_Awaken", "Exits Intro_Awaken into combat")
	_assert(not boss.hurtbox.invulnerable, "Boss becomes vulnerable after Intro_Awaken")

	# 3. Crane Sweep: warning, damage in front, safe behind, no backhand in Phase 1
	await _reset(boss, player, Vector3(0.0, 0.0, 3.0))
	sm.transition_to(&"P1_CraneSweep_Windup", {}, true)
	_assert(is_instance_valid(boss.vfx._warning), "Crane windup shows a floor warning")
	var hp: float = player.health.current_health
	await _wait_until(func() -> bool: return boss.crane_sweep_hitbox.is_active(), 90)
	_assert(boss.crane_sweep_hitbox.is_active(), "Crane hitbox activates")
	await _wait_until(func() -> bool: return not sm.get_current_state_name().begins_with("P1_CraneSweep"), 90)
	_assert(player.health.current_health < hp, "Crane Sweep damages a player standing in the wedge")
	_assert(not boss.crane_sweep_hitbox.is_active(), "Crane hitbox deactivates")
	await _reset(boss, player, Vector3(0.0, 0.0, -2.6))
	hp = player.health.current_health
	sm.transition_to(&"P1_CraneSweep_Slash", {}, true)
	await _step_physics(30)
	_assert_eq(player.health.current_health, hp, "Crane Sweep misses a player behind the boss")

	# 4. Crusher Slam hits where the warning is; Phase 2 adds a shock ring
	var rings: Array[bool] = []
	boss.shock_ring_released.connect(func() -> void: rings.append(true))
	await _reset(boss, player, Vector3(0.0, 0.0, 2.2))
	hp = player.health.current_health
	sm.transition_to(&"P1_CrusherSlam", {}, true)
	await _step_physics(60)
	_assert(player.health.current_health < hp, "Crusher Slam damages the player it aimed at")
	_assert(rings.is_empty(), "No shock ring in Phase 1")
	boss.current_phase = 2
	sm.transition_to(&"P1_CrusherSlam", {}, true)
	await _step_physics(60)
	_assert_eq(rings.size(), 1, "Phase 2 Crusher Slam releases a shock ring")
	await _reset(boss, player, Vector3(0.0, 0.0, 6.5))
	boss.current_phase = 2
	sm.transition_to(&"P1_CraneSweep_Slash", {}, true)
	# States count drawn frames, which a busy computer squeezes between the physics steps: wait for the change itself.
	for i in 60:
		await _step_physics(1)
		if sm.get_current_state_name() != &"P1_CraneSweep_Slash":
			break
	_assert_eq(sm.get_current_state_name(), &"P1_CraneSweep_Reverse", "Phase 2 crane follows up with the backhand")

	# 5. Missile Barrage
	await _reset(boss, player, Vector3(0.0, 0.0, 8.0))
	missiles_spawned.clear()
	sm.transition_to(&"P1_MissileBarrage", {}, true)
	await _step_physics(80)
	_assert_eq(missiles_spawned.size(), 4, "Missile Barrage fires 4 missiles")
	for m in missiles_spawned:
		if is_instance_valid(m):
			m.queue_free()
	await _reset(boss, player, Vector3(0.0, 0.0, 5.5))
	hp = player.health.current_health
	var live_missile := boss.spawn_homing_missile(1)
	await _wait_until(func() -> bool: return player.health.current_health < hp, 90)
	_assert(player.health.current_health < hp, "Homing missile damages the player")
	live_missile = boss.spawn_homing_missile(1)
	await _step_physics(6)
	player.global_position = live_missile.global_position + Vector3(0.0, -live_missile.global_position.y, 2.0)
	var reflected := ProjectileReflector.reflect_around(player, player.global_position, 4.4)
	_assert(live_missile in reflected, "Root-Slam can reflect the new missiles")
	var boss_hp := boss.health.current_health
	await _wait_until(func() -> bool: return boss.health.current_health < boss_hp, 120)
	_assert(boss.health.current_health < boss_hp, "Reflected missile damages the boss")

	# 6. Tread Charge: runs along its lane, crashes into walls, stunned with bonus damage
	await _reset(boss, player, Vector3(0.0, 0.0, 7.0))
	sm.transition_to(&"Tread_Charge", {}, true)
	var start := boss.global_position
	await _wait_until(func() -> bool: return boss.ram_hitbox.is_active(), 80)
	_assert(boss.ram_hitbox.is_active(), "Charge activates the ram")
	hp = player.health.current_health
	await _wait_until(func() -> bool: return sm.get_current_state_name() != &"Tread_Charge", 150)
	_assert(player.health.current_health < hp, "Charge damages a player in the lane")
	_assert(boss.global_position.distance_to(start) > 5.0, "Charge covers ground (%.1f m)" % boss.global_position.distance_to(start))
	await _reset(boss, player, Vector3(0.0, 0.0, 9.0))
	boss.global_position = arena.boss_room.global_position + Vector3(0.0, 0.0, 4.0)
	player.global_position = arena.boss_room.global_position + Vector3(5.0, 0.0, 8.5)
	sm.transition_to(&"Tread_Charge", {}, true)
	await _wait_until(func() -> bool: return sm.get_current_state_name() == &"Wall_Crash", 200)
	_assert_eq(sm.get_current_state_name(), &"Wall_Crash", "Charge into a wall crashes")
	_assert(boss.health.damage_multiplier > 1.3, "Crashed boss takes bonus damage")
	_assert(not boss.ram_hitbox.is_active(), "Ram is off after the crash")

	# 7. Slag Mortar: impact, burning pool, clean-up
	var slag: Array[MoltenSlagHazard] = []
	boss.slag_launched.connect(func(h: MoltenSlagHazard, _i: int) -> void: slag.append(h))
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0))
	sm.transition_to(&"Slag_Mortar", {}, true)
	await _step_physics(80)
	_assert_eq(slag.size(), 3, "Slag Mortar lobs 3 globs in Phase 1")
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0))
	hp = player.health.current_health
	var glob := boss.launch_slag(player.global_position, 0)
	await _wait_until(func() -> bool: return glob.has_landed(), 90)
	await _step_physics(2)
	var hp_impact: float = player.health.current_health
	_assert(hp_impact < hp, "Slag impact damages the player")
	await _wait_until(func() -> bool: return player.health.current_health < hp_impact, 120)
	_assert(player.health.current_health < hp_impact, "Slag pool keeps burning")
	player.global_position += Vector3(4.0, 0.0, 0.0)
	await _step_physics(int(data.slag_pool_lifetime * 60.0) + 10)
	_assert(not is_instance_valid(glob), "Slag pool expires")

	# 8. Attack string ends in a venting window
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0))
	boss.ai.string_remaining = 1
	sm.transition_to(&"P1_CrusherSlam", {}, true)
	await _wait_until(func() -> bool: return sm.get_current_state_name() == &"Vent_Winded", 120)
	_assert_eq(sm.get_current_state_name(), &"Vent_Winded", "Boss vents after its attack string")
	_assert(boss.health.damage_multiplier > 1.0, "Venting boss takes bonus damage")
	for i in range(40):
		boss.ai.last_attack = &"P1_CrusherSlam"
		_assert_quiet(not boss.ai.get_attack_weights(3.0, Vector3(1, 0, -2)).has(&"P1_CrusherSlam"), "Never repeats the last attack")

	# 9. Poise break
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0))
	boss.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.MID, 1.0, Vector3.FORWARD, player, data.poise_max + 5.0))
	_assert_eq(poise_breaks.size(), 1, "Poise damage emits poise_broken")
	_assert_eq(sm.get_current_state_name(), &"Stagger_Overheat", "Poise break staggers")
	_assert(boss.health.damage_multiplier > 1.4, "Stagger bonus damage active")
	await _step_physics(int(data.overheat_stagger_duration * 60.0) + 6)
	_assert(is_equal_approx(boss.health.damage_multiplier, boss.get_base_damage_multiplier()), "Bonus damage ends with the stagger")

	# 10. Breakable parts: struck side breaks, armour disappears, behaviour changes
	boss.health.current_health = boss.health.max_health
	boss._part_health[HarvesterBoss.PART_BOILER] = 10.0
	await _reset(boss, player, Vector3(0.0, 0.0, -2.4))
	boss.hurtbox.receive_hit(HitData.create(12.0, HitData.HitStrength.MID, 1.0, Vector3.FORWARD, player, 1.0))
	_assert(not boss.is_part_intact(HarvesterBoss.PART_BOILER), "Hitting the back breaks the boiler jacket")
	_assert(not (boss.model_root.find_child("Boiler_Armor", true, false) as Node3D).visible, "Broken armour is hidden")
	_assert_eq(sm.get_current_state_name(), &"PartBreak_Recoil", "Losing a part makes the boss recoil")
	_assert(is_equal_approx(boss.get_base_damage_multiplier(), 1.0 + data.part_break_damage_bonus), "Broken part raises damage taken")
	boss._part_health[HarvesterBoss.PART_POD] = 0.0
	_assert_eq(boss.get_missile_count(), data.broken_pod_missile_count, "Broken pod fires fewer missiles")
	boss._part_health[HarvesterBoss.PART_CRANE] = 0.0
	boss.current_phase = 2
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0), 2)
	sm.transition_to(&"P1_CraneSweep_Slash", {}, true)
	await _step_physics(40)
	_assert(sm.get_current_state_name() != &"P1_CraneSweep_Reverse", "Broken crane loses the backhand")

	# 11. Phase 2: furnace opens, grates light up, vacuum pulls, slam follows
	await _reset(boss, player, Vector3(0.0, 0.0, 8.0))
	boss.health.initialize(boss.stats.max_health)
	boss.hurtbox.receive_hit(HitData.create(boss.stats.max_health * 0.5, HitData.HitStrength.MID, 4.0, Vector3.FORWARD, player, 1.0))
	_assert_eq(sm.get_current_state_name(), &"P2_Transition_OpenFurnace", "Crossing 50% HP opens the furnace")
	_assert_eq(boss.current_phase, 2, "Boss switched to Phase 2")
	_assert_eq(phase2_events.size(), 1, "Phase 2 heated floor hazards activated")
	_assert(arena.heated_grates[0].enabled, "HeatedGrateHazard enabled in Phase 2")
	for grate in arena.heated_grates:
		grate.set_enabled(false)
	await _wait_until(func() -> bool: return sm.get_current_state_name() == &"P2_VacuumPull_Loop", 130)
	_assert_eq(sm.get_current_state_name(), &"P2_VacuumPull_Loop", "Transition chains into the vacuum")
	_assert(boss.vfx.is_intake_active(), "Vacuum VFX active")
	var dist := boss.global_position.distance_to(player.global_position)
	await _step_physics(30)
	_assert(boss.global_position.distance_to(player.global_position) < dist - 0.5, "Vacuum pulls the player in")
	await _wait_until(func() -> bool: return boss.furnace_ring_hitbox.is_active(), 220)
	_assert_eq(sm.get_current_state_name(), &"P2_FurnaceSlam_Close", "Vacuum ends in the Furnace Slam")
	_assert(boss.furnace_ring_hitbox.is_active(), "Furnace ring hitbox activates")

	# 12. Heavy hit chokes the open furnace, a light one does not
	await _reset(boss, player, Vector3(0.0, 0.0, 7.0), 2)
	await _wait_until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 60) # The last hit stopped time.
	sm.transition_to(&"P2_VacuumPull_Loop", {}, true)
	await _step_physics(28)
	boss.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.LIGHT, 1.0, Vector3.FORWARD, player, 1.0))
	_assert_eq(sm.get_current_state_name(), &"P2_VacuumPull_Loop", "Light hit does not choke the furnace")
	boss.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.HEAVY, 1.0, Vector3.FORWARD, player, 1.0))
	_assert_eq(sm.get_current_state_name(), &"Stagger_Overheat", "Heavy hit chokes the furnace")

	# 13. Flame Sweep burns in the open; pillars give cover
	await _reset(boss, player, Vector3(0.0, 0.0, 5.0), 2)
	sm.transition_to(&"P2_FlameSweep", {}, true)
	_assert(is_instance_valid(boss.vfx._warning), "Flame Sweep shows its floor warning")
	hp = player.health.current_health
	await _wait_until(func() -> bool: return sm.get_current_state_name() != &"P2_FlameSweep", 260)
	_assert(player.health.current_health < hp, "Flame Sweep burns a player in the open")
	_assert(not boss.flame_burning, "Flame jet goes out")
	await _reset(boss, player, Vector3(0.0, 0.0, 5.0), 2)
	boss.global_position = arena.boss_room.global_position + Vector3(2.0, 0.0, 1.5)
	player.global_position = arena.boss_room.global_position + Vector3(7.9, 0.0, 1.5)
	hp = player.health.current_health
	sm.transition_to(&"P2_FlameSweep", {}, true)
	await _wait_until(func() -> bool: return sm.get_current_state_name() != &"P2_FlameSweep", 260)
	_assert_eq(player.health.current_health, hp, "A pillar blocks the flames")

	# 14. Heated grate damages the player
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0), 2)
	var grate_hazard := arena.heated_grates[0]
	player.global_position = Vector3(grate_hazard.global_position.x, 0.0, grate_hazard.global_position.z)
	hp = player.health.current_health
	grate_hazard.set_enabled(true)
	grate_hazard._set_phase(HeatedGrateHazard.Phase.ERUPTING)
	await _step_physics(3)
	_assert(player.health.current_health < hp, "HeatedGrateHazard damages the player")

	# 15. Frenzy at 25%, and a killing blow never restarts a phase
	var frenzies: Array[bool] = []
	boss.frenzy_started.connect(func() -> void: frenzies.append(true))
	await _reset(boss, player, Vector3(0.0, 0.0, 6.0), 2)
	var to_frenzy := (boss.health.current_health - boss.health.max_health * 0.2) / boss.health.damage_multiplier
	boss.hurtbox.receive_hit(HitData.create(to_frenzy, HitData.HitStrength.MID, 4.0, Vector3.FORWARD, player, 1.0))
	_assert_eq(boss.current_phase, 3, "Crossing 25% HP starts the frenzy")
	_assert_eq(frenzies.size(), 1, "frenzy_started emitted once")

	# 16. Defeat -> liberation -> elevator
	await _step_physics(10)
	boss.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 10.0, Vector3.FORWARD, player))
	await _step_physics(4)
	_assert_eq(sm.get_current_state_name(), &"Death_PlantLiberation", "Lethal hit enters Death_PlantLiberation")
	_assert(not arena.heated_grates[0].enabled, "Heated grates shut off on boss death")
	_assert(boss.global_position.y >= -0.05, "Dead boss stays grounded on floor (y=%.3f)" % boss.global_position.y)
	await _step_physics(int(data.death_liberation_duration * 60.0) + 6)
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


## Parks the boss in Idle at its spawn facing `offset` side, with the player there at full health.
func _reset(boss: HarvesterBoss, player: Node3D, offset: Vector3, phase: int = 1) -> void:
	boss.state_machine.transition_to(&"Idle", {}, true)
	boss.current_phase = phase
	boss.ai.string_remaining = 9
	boss.poise_accumulated = 0.0
	boss.rotation.y = PI
	boss.movement.halt_immediately()
	boss._state_delay_remaining = 1.0
	boss.global_position = (boss.get_parent() as Node3D).global_position + Vector3(0.0, 0.0, -2.5)
	player.global_position = boss.global_position + offset
	await _step_physics(2)
	player.hurtbox.invulnerable = false
	player.health.current_health = player.health.max_health
	player.global_position = boss.global_position + offset
	boss.rotation.y = PI
	boss._state_delay_remaining = 1.0


func _wait_until(condition: Callable, max_frames: int) -> void:
	for _i in range(max_frames):
		if condition.call():
			return
		await physics_frame


## Reports only failures; for checks repeated many times.
func _assert_quiet(cond: bool, label: String) -> void:
	if not cond:
		_assert(false, label)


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
