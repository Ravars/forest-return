extends SceneTree
## Headless checks for the Conduit-Centipede's fight mechanics: armour plates, attack strings,
## chained lunges, wall baiting, rush derail, shield nova, acid spit, geysers and shock rings.

var _failures: int = 0
var arena: ConduitCentipedeArenaController
var boss: ConduitCentipedeBoss
var player: PlayerBase


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(cond: bool, msg: String) -> void:
	print("  [PASS] " if cond else "  [FAIL] ", msg)
	if not cond:
		_failures += 1


func _step(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _state() -> StringName:
	return boss.state_machine.get_current_state_name()


func _wait_for(state: StringName, max_frames: int) -> bool:
	for _i in range(max_frames):
		if _state() == state:
			return true
		await physics_frame
	return _state() == state


func _hit(damage: float, heavy: bool = false, poise: float = 0.0) -> void:
	var strength := HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.MID
	boss.hurtbox.receive_hit(HitData.create(damage, strength, 0.0, Vector3.FORWARD, player, poise, heavy))


## Fresh fight with the boss parked in idle at `boss_at`, the player at `player_at`.
func _start(boss_at: Vector3, player_at: Vector3, phase: int = 1) -> void:
	if arena != null:
		arena.queue_free()
		await _step(2)
	arena = (load("res://scenes/rooms/floor2_boss_fight.tscn") as PackedScene).instantiate()
	arena.auto_change_scene_on_lift = false
	arena.play_intro = false
	root.add_child(arena)
	await _step(4)
	boss = arena.boss
	player = arena.player as PlayerBase
	player.input_controller.use_simulated_input = true
	player.health.initialize(5000.0)
	boss.current_phase = phase
	boss.ai.reset_string()
	boss.global_position = boss_at
	boss.rotation.y = atan2(boss_at.x - player_at.x, boss_at.z - player_at.z)
	player.global_position = player_at + Vector3(0.0, 0.05, 0.0)
	_hold()
	await _step(4)


func _hold() -> void:
	boss.state_machine.transition_to(&"Idle_CoilBreath", {}, true)
	boss._state_delay_remaining = 999.0


func _run_tests() -> void:
	print("=== Conduit-Centipede mechanics ===")
	await _test_intro()
	await _test_plates()
	await _test_strings()
	await _test_lunge()
	await _test_wall_bait()
	await _test_rush()
	await _test_shield()
	await _test_tail_follow_up()
	await _test_spit()
	await _test_pipe_hunt()
	await _test_frenzy()
	if _failures == 0:
		print("=== ALL CENTIPEDE MECHANICS TESTS PASSED ===")
	else:
		print("=== CENTIPEDE MECHANICS: %d FAILURES ===" % _failures)
	arena.queue_free()
	await _step(2)
	quit(1 if _failures > 0 else 0)


func _test_intro() -> void:
	await _start(Vector3(0, 0, -2.5), Vector3(0, 0, 9))
	boss.state_machine.transition_to(&"Intro_Emerge")
	await _step(10)
	_assert(boss.hurtbox.invulnerable and not boss.model_root.visible, "Intro: boss waits hidden and untouchable")
	_assert(await _wait_for(&"PipeErupt_Ambush", 90), "Intro: boss bursts out of the floor")
	await _step(70)
	_assert(boss.model_root.visible and not boss.hurtbox.invulnerable, "Intro: boss is visible and vulnerable afterwards")
	_assert(is_equal_approx(player.health.current_health, player.health.max_health), "Intro: the player at the entrance is not hit")


func _test_plates() -> void:
	await _start(Vector3.ZERO, Vector3(0.2, 0, -4.2))
	_hit(boss.boss_data.plate_health * 0.6)
	_assert(boss.segments_broken == 0, "Plates: one hit does not break a plate")
	_hit(boss.boss_data.plate_health * 0.6)
	_assert(boss.segments_broken == 1 and boss.last_broken_plate == "Seg_01_Neck", "Plates: repeated hits at the head break the neck plate (%s)" % boss.last_broken_plate)
	_assert(_state() == &"SegmentBreak_Recoil", "Plates: breaking one interrupts the boss")
	_assert(is_equal_approx(boss.health.damage_multiplier, 1.1), "Plates: damage taken rises by 10%")
	player.global_position = boss.get_segment_position("Seg_06_Rear") + Vector3(-1.2, 0, 1.2)
	_hit(boss.boss_data.plate_health)
	_assert(boss.last_broken_plate == "Seg_06_Rear" or boss.last_broken_plate == "Seg_05_MidB", "Plates: hits at the back break a back plate (%s)" % boss.last_broken_plate)
	boss.plan_acid_vent()
	_assert(boss.acid_spots.size() == boss.get_intact_nozzle_count(), "Plates: broken nozzles remove acid clouds (%d left)" % boss.acid_spots.size())


func _test_strings() -> void:
	await _start(Vector3.ZERO, Vector3(0, 0, 5))
	boss._state_delay_remaining = 0.0
	var attacks: Array[StringName] = []
	var on_change := func(_from: StringName, to: StringName) -> void:
		if to == boss.ai.last_attack and (attacks.is_empty() or attacks.back() != to):
			attacks.append(to)
	boss.state_machine.state_changed.connect(on_change)
	var winded := await _wait_for(&"Vent_Winded", 900)
	_assert(winded and attacks.size() == 2, "Strings: phase 1 vents after two different attacks (%s)" % str(attacks))
	_assert(boss.health.damage_multiplier > boss.get_base_damage_multiplier(), "Strings: venting boss takes bonus damage")


func _test_lunge() -> void:
	await _start(Vector3(0, 0, -4), Vector3(0, 0, 1.5))
	var lunges := [0]
	boss.state_machine.state_changed.connect(func(_f: StringName, to: StringName) -> void:
		if to == &"Mandible_SnapLunge":
			lunges[0] += 1
	)
	boss.state_machine.transition_to(&"Mandible_SnapLunge")
	await _step(30)
	_assert(is_equal_approx(player.health.current_health, player.health.max_health), "Lunge: half a second of warning before it can hit")
	await _step(24)
	_assert(player.health.current_health < player.health.max_health, "Lunge: hits a player who stays in the lane")

	await _start(Vector3(0, 0, -4), Vector3(0, 0, 1.5))
	boss.state_machine.transition_to(&"Mandible_SnapLunge")
	await _step(30)
	player.global_position = Vector3(4.0, 0.05, 1.5)
	await _step(40)
	_assert(is_equal_approx(player.health.current_health, player.health.max_health), "Lunge: a late sidestep avoids it")

	await _start(Vector3(0, 0, -2), Vector3(0, 0, 3), 3)
	lunges[0] = 0
	boss.state_machine.state_changed.connect(func(_f: StringName, to: StringName) -> void:
		if to == &"Mandible_SnapLunge":
			lunges[0] += 1
			player.global_position = -boss.global_position * 0.5
	)
	boss.state_machine.transition_to(&"Mandible_SnapLunge")
	await _step(260)
	_assert(lunges[0] >= 3 or _state() == &"Wall_Crash", "Lunge: chains three snaps in the frenzy (%d)" % lunges[0])


func _test_wall_bait() -> void:
	await _start(Vector3(8.0, 0, 1.0), Vector3(11.6, 0, 1.0))
	boss.state_machine.transition_to(&"Mandible_SnapLunge")
	_assert(await _wait_for(&"Wall_Crash", 80), "Wall bait: lunging into a wall crashes the boss")
	_assert(boss.health.damage_multiplier >= 1.35, "Wall bait: crashed boss takes bonus damage")
	_assert(not boss.ai.is_ready(&"Mandible_SnapLunge") and not boss.ai.is_ready(&"Slither_Rush"), "Wall bait: charges are locked for a while afterwards")


func _test_rush() -> void:
	await _start(Vector3(0, 0, -3), Vector3(0, 0, 0.8), 2)
	boss.state_machine.transition_to(&"Slither_Rush")
	var farthest := 0.0
	var crashed := false
	var trail := 0
	for _i in range(360):
		await physics_frame
		if _state() != &"Slither_Rush":
			break
		farthest = maxf(farthest, boss.global_position.distance_to(boss.arena_center))
	for child in boss.get_parent().get_children():
		trail += int(child is CorrosiveMistHazard)
	crashed = _state() == &"Wall_Crash"
	_assert(not crashed and _state() == &"Mandible_SnapLunge", "Rush: clears the arena props and ends in a lunge (%s)" % _state())
	_assert(farthest > 5.6 and farthest < 8.0, "Rush: follows the perimeter ring (max radius %.1f)" % farthest)
	_assert(trail >= 3, "Rush: leaves an acid trail in phase 2 (%d puddles)" % trail)

	await _start(Vector3(0, 0, -3), Vector3(0, 0, 0.8))
	boss.state_machine.transition_to(&"Slither_Rush")
	await _step(80)
	_hit(10.0)
	_assert(_state() == &"Slither_Rush", "Rush: normal hits do not stop it")
	_hit(10.0, true)
	_assert(_state() == &"Wall_Crash", "Rush: a heavy hit derails it")


func _test_shield() -> void:
	await _start(Vector3.ZERO, Vector3(0, 0, 3.4))
	boss.state_machine.transition_to(&"CoilShield_Guard")
	await _step(60)
	_hit(10.0)
	_assert(_state() == &"CoilShield_Guard" and is_equal_approx(player.health.current_health, player.health.max_health), "Shield: light hits do not break it")
	await _step(70)
	_assert(player.health.current_health < player.health.max_health, "Shield: left unbroken, the nova hits nearby players")

	await _start(Vector3.ZERO, Vector3(0, 0, 3.4))
	boss.state_machine.transition_to(&"CoilShield_Guard")
	await _step(60)
	_hit(10.0, true)
	await _step(70)
	_assert(is_equal_approx(player.health.current_health, player.health.max_health), "Shield: a heavy hit cancels the nova")
	_assert(_state() == &"SegmentBreak_Recoil", "Shield: breaking it leaves a long opening")


func _test_tail_follow_up() -> void:
	for rear_broken: bool in [false, true]:
		await _start(Vector3.ZERO, Vector3(0, 0, 8), 2)
		if rear_broken:
			boss._break_plate("Seg_06_Rear")
		var whips := [0]
		boss.state_machine.state_changed.connect(func(_f: StringName, to: StringName) -> void:
			whips[0] += int(to == &"TailPincer_Sweep")
		)
		boss.state_machine.transition_to(&"TailPincer_Sweep")
		await _step(140)
		_assert(whips[0] == (1 if rear_broken else 2), "Tail: %d whip(s) with the rear plate %s" % [whips[0], "broken" if rear_broken else "intact"])


func _test_spit() -> void:
	await _start(Vector3(0, 0, -4), Vector3(0, 0, 3))
	boss.state_machine.transition_to(&"Acid_Spit")
	await _step(42)
	var globs := 0
	for child in boss.get_parent().get_children():
		globs += int(child is ToxicDropletProjectile)
	_assert(globs == 3, "Spit: fires a fan of three globs in phase 1 (%d)" % globs)
	var before := boss.health.current_health
	await _step(18)
	_hold()
	var reflected := ProjectileReflector.reflect_around(player, player.global_position, 6.0)
	await _step(60)
	_assert(reflected.size() > 0 and boss.health.current_health < before, "Spit: reflected globs hurt the boss (%d reflected, %.0f damage)" % [reflected.size(), before - boss.health.current_health])


func _test_pipe_hunt() -> void:
	await _start(Vector3(0, 0, -4), Vector3(0, 0, 3), 2)
	var geysers := [0]
	var rings := [0]
	boss.get_parent().child_entered_tree.connect(func(node: Node) -> void:
		geysers[0] += int(node is PipeGeyserHazard)
		rings[0] += int(node is ShockRingHazard)
	)
	boss.state_machine.transition_to(&"PipeDive_Submerge")
	await _wait_for(&"Pipe_Hunt", 80)
	await _step(12)
	_assert(is_equal_approx(player.health.current_health, player.health.max_health), "Hunt: geysers warn before erupting")
	await _step(50)
	_assert(player.health.current_health < player.health.max_health, "Hunt: standing still gets hit by a geyser")
	_assert(await _wait_for(&"PipeErupt_Ambush", 240), "Hunt: boss surfaces after the geysers")
	_assert(geysers[0] == 3, "Hunt: three geysers in phase 2 (%d)" % geysers[0])
	player.global_position = Vector3(boss.global_position.x, 0.05, boss.global_position.z + 7.0)
	var hp := player.health.current_health
	await _step(75)
	_assert(rings[0] == 1 and player.health.current_health < hp, "Hunt: the eruption's shock ring reaches distant players")


func _test_frenzy() -> void:
	await _start(Vector3.ZERO, Vector3(0, 0, 4))
	_hit(boss.health.max_health * 0.55)
	_assert(boss.current_phase == 2 and _state() == &"PipeDive_Submerge", "Phases: 50% starts phase 2 with a dive")
	boss.state_machine.transition_to(&"Idle_CoilBreath", {}, true)
	_hit(boss.health.max_health * 0.22)
	_assert(boss.current_phase == 3, "Phases: 25% starts the frenzy")
	_hit(99999.0)
	await _step(3)
	_assert(boss.health.is_dead and _state() == &"Death_Liberation", "Phases: a killing blow always ends in the liberation")
