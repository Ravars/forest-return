extends SceneTree
## Headless integration test suite for Enemy 03: The Mulch-Spitter.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path forest-return --script res://tests/test_mulch_spitter.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Mulch-Spitter Verification Suite ===")

	var arena := Node3D.new()
	root.add_child(arena)

	# Static floor
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(50, 1, 50)
	floor_shape.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)

	# Mock player with Hurtbox3D on PlayerHurtbox layer (bit 16)
	var player := Node3D.new()
	player.name = "MockPlayer"
	player.add_to_group(&"player")
	player.position = Vector3(0, 0, 25.0) # Outside detection range (15m)
	arena.add_child(player)

	var player_hurtbox := Hurtbox3D.new()
	player_hurtbox.owner_entity = player
	player_hurtbox.collision_layer = 16
	player_hurtbox.collision_mask = 0
	player_hurtbox.monitoring = false
	var ph_shape := CollisionShape3D.new()
	var ph_box := BoxShape3D.new()
	ph_box.size = Vector3(1.2, 1.6, 1.2)
	ph_shape.shape = ph_box
	ph_shape.position = Vector3(0, 0.8, 0)
	player_hurtbox.add_child(ph_shape)
	player.add_child(player_hurtbox)

	var player_hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		player_hits.append(hd)
	)

	var packed: PackedScene = load("res://scenes/enemies/mulch_spitter/mulch_spitter.tscn")
	_assert(packed != null, "Loaded mulch_spitter.tscn")
	var spitter := packed.instantiate() as MulchSpitterEnemy
	_assert(spitter != null, "Instantiated MulchSpitterEnemy")
	arena.add_child(spitter)

	var spawned_projectiles: Array[SludgeGlobProjectile] = []
	var spawned_puddles: Array[AcidMossPuddle] = []
	var slow_events: Array[float] = []
	spitter.projectile_launched.connect(func(proj: SludgeGlobProjectile) -> void:
		spawned_projectiles.append(proj)
		proj.impacted.connect(func(_pos: Vector3, puddle: AcidMossPuddle) -> void:
			if puddle != null:
				spawned_puddles.append(puddle)
				puddle.target_slow_started.connect(func(_t: Node, mult: float) -> void:
					slow_events.append(mult)
				)
		)
	)

	await _step_physics(2)

	# 1. Verify all 10 animations exist
	var expected_clips: Array[StringName] = [
		&"Idle_Hover",
		&"Move_Glide",
		&"Move_Retreat",
		&"Attack_Windup",
		&"Attack_Lob",
		&"Attack_Reload",
		&"DomeBreak_Stagger",
		&"Move_GroundedHobble",
		&"Hit_React",
		&"Death",
	]
	for clip in expected_clips:
		_assert(spitter.anim_controller.has_clip(clip), "Has animation clip: " + String(clip))

	# 2. Starts in Idle_Hover
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Idle_Hover", "Starts in Idle_Hover")

	# 3. Close player triggers Move_Retreat (HP > 50%)
	player.position = Vector3(0, 0, 3.0)
	await _step_physics(3)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Move_Retreat", "Close player triggers Move_Retreat when HP > 50%")

	# 4. Optimal range -> Attack_Windup -> Attack_Lob -> Attack_Reload -> Move_Glide
	spitter.global_position = Vector3.ZERO
	spitter.movement.halt_immediately()
	player.position = Vector3(0, 0, 8.0)
	spitter.state_machine.transition_to(&"Move_Glide", {}, true)
	await _step_physics(3)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Attack_Windup", "Optimal range transitions to Attack_Windup")
	_assert(spitter.landing_reticle.visible, "LandingReticle visible during Attack_Windup")

	# Wait 0.65s windup -> Attack_Lob (~42 frames)
	await _step_physics(42)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Attack_Lob", "Transitions Attack_Windup -> Attack_Lob")

	# Wait 0.35s lob -> Attack_Reload (~24 frames)
	await _step_physics(24)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Attack_Reload", "Transitions Attack_Lob -> Attack_Reload")
	_assert_eq(spawned_projectiles.size(), 1, "Spawned 1 SludgeGlobProjectile during Attack_Lob")

	# Wait 0.45s reload -> Move_Glide (~30 frames) + projectile flight (0.60s)
	await _step_physics(45)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Move_Glide", "Returns to Move_Glide after Attack_Reload when HP > 50%")
	_assert_eq(spawned_puddles.size(), 1, "SludgeGlobProjectile spawned AcidMossPuddle on impact")
	_assert_eq(player_hits.size(), 1, "SludgeGlobProjectile splash Hitbox3D damaged player Hurtbox3D once")
	_assert(slow_events.size() >= 1, "AcidMossPuddle detected player and triggered Slow")

	# 5. Light hit during Move_Glide -> Hit_React -> Move_Glide
	spitter.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player))
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Hit_React", "Light hit triggers Hit_React")
	await _step_physics(16)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Move_Glide", "Recovers from Hit_React -> Move_Glide")

	# 6. 50% HP Glass-Break cancels Attack_Windup -> DomeBreak_Stagger -> Move_GroundedHobble
	spitter.state_machine.transition_to(&"Attack_Windup", {}, true)
	_assert(spitter.landing_reticle.visible, "Reticle visible before dome break")
	# Current HP is 50/60; deal 22 light damage -> drops to 28/60 (<= 50%)
	spitter.hurtbox.receive_hit(HitData.create(22.0, HitData.HitStrength.LIGHT, 5.0, Vector3.BACK, player))
	_assert(spitter.is_dome_broken, "50% HP threshold sets is_dome_broken = true")
	_assert_eq(spitter.state_machine.get_current_state_name(), &"DomeBreak_Stagger", "50% HP cancels Attack_Windup -> DomeBreak_Stagger")
	_assert(not spitter.landing_reticle.visible, "LandingReticle hides on DomeBreak_Stagger cancel")

	# Wait 0.55s stagger -> Move_GroundedHobble (~36 frames)
	await _step_physics(36)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Move_GroundedHobble", "Transitions DomeBreak_Stagger -> Move_GroundedHobble")

	# 7. After dome break, close player does NOT trigger Move_Retreat
	player.position = spitter.global_position + Vector3(0, 0, 2.5)
	await _step_physics(4)
	_assert(spitter.state_machine.get_current_state_name() != &"Move_Retreat", "Cannot Move_Retreat after glass dome breaks")

	# 8. Lethal hit -> Death
	spitter.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.MID, 6.0, Vector3.BACK, player))
	await _step_physics(2)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Death", "Lethal hit transitions to Death")
	_assert(spitter.health.is_dead, "HealthComponent marked dead")
	_assert(spitter.hurtbox.invulnerable, "Hurtbox3D invulnerable on Death")

	spitter.queue_free()
	for puddle in get_nodes_in_group(AcidMossPuddle.GROUP):
		puddle.queue_free()
	await _test_return(arena, player, player_hits)
	await _test_sludge_and_others(arena, player)
	await _test_panic(arena, player)
	await _test_shared_aim(arena, player)
	await _test_enemies_freed_on_gold(arena)

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL MULCH-SPITTER TESTS PASSED ===")
		quit(0)
	else:
		print("=== MULCH-SPITTER TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  FAIL: ", f)
		quit(1)


func _spawn(path: String, arena: Node3D, at: Vector3) -> EnemyBase:
	var enemy := (load("res://scenes/enemies/%s.tscn" % path) as PackedScene).instantiate() as EnemyBase
	enemy.position = at
	arena.add_child(enemy)
	return enemy


func _test_return(arena: Node3D, player: Node3D, player_hits: Array[HitData]) -> void:
	player.position = Vector3(0, 0, 7)
	var spitter := _spawn("mulch_spitter/mulch_spitter", arena, Vector3.ZERO) as MulchSpitterEnemy
	await _step_physics(2)
	spitter.start_attack_cooldown(60.0)
	player_hits.clear()
	var puddles: Array[AcidMossPuddle] = []
	var glob := spitter.spawn_sludge_projectile(player.position)
	glob.impacted.connect(func(_at: Vector3, puddle: AcidMossPuddle) -> void: puddles.append(puddle))
	await _step_physics(40)
	var swing := Area3D.new()
	swing.set_script(load("res://scripts/combat/hitbox_3d.gd"))
	swing.collision_mask = 64
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	(box.shape as BoxShape3D).size = Vector3(2.4, 1.2, 2.4)
	swing.add_child(box)
	player.add_child(swing)
	swing.position = Vector3(0, 0.9, -1.2)
	(swing as Hitbox3D).owner_entity = player
	(swing as Hitbox3D).activate(HitData.create(5.0, HitData.HitStrength.LIGHT, 2.0, Vector3.FORWARD, player))
	await _step_physics(8)
	_assert(is_instance_valid(glob) and glob.serves_player, "A light swing from the floor sends the glob back")
	swing.queue_free()
	await _step_physics(34)
	_assert(spitter.is_dome_broken, "It breaks the dome of the spitter that threw it")
	_assert(player_hits.is_empty(), "The returned glob does not hurt the player")
	_assert(puddles.size() == 1 and puddles[0].serves_player, "It leaves a gold puddle")
	spitter.global_position = puddles[0].global_position
	var hp := spitter.health.current_health
	var flyers: Array[EnemyBase] = []
	for path: String in ["crate_dropper/crate_dropper", "glasswing_skimmer/glasswing_skimmer"]:
		var flyer := _spawn(path, arena, puddles[0].global_position)
		flyer.state_machine.process_mode = Node.PROCESS_MODE_DISABLED
		flyers.append(flyer)
	for _i in range(50):
		await physics_frame
		for flyer in flyers:
			flyer.global_position = puddles[0].global_position
	for flyer in flyers:
		_assert(is_equal_approx(flyer.health.get_health_ratio(), 1.0) and is_equal_approx(flyer.movement.get_slow_multiplier(), 1.0), "A puddle leaves %s alone, it flies" % flyer.stats.display_name)
		flyer.queue_free()
	_assert(spitter.health.current_health < hp, "The gold puddle eats at enemies")
	spitter.global_position = puddles[0].global_position
	await _step_physics(2)
	_assert(spitter.movement.get_slow_multiplier() < 1.0, "It slows them")
	player.position = puddles[0].global_position
	await _step_physics(3)
	_assert(puddles[0].get_slowed_targets().is_empty(), "It leaves the player alone")
	puddles[0].queue_free()
	await _step_physics(2)
	_assert(is_equal_approx(spitter.movement.get_slow_multiplier(), 1.0), "The slow ends with the puddle")
	spitter.queue_free()
	await _step_physics(2)


func _test_sludge_and_others(arena: Node3D, player: Node3D) -> void:
	player.position = Vector3(20, 0, 20)
	var attack: MulchSpitterAttackData = load("res://resources/enemies/mulch_spitter/mulch_spitter_lob.tres")
	var puddle := AcidMossPuddle.spawn(arena, Vector3(-10, 0, 0), attack, 2.1, 20.0, false)
	var isopod := _spawn("scrap_isopod/scrap_isopod", arena, Vector3(-10, 0, -4)) as ScrapIsopodEnemy
	await _step_physics(2)
	isopod.reset_roll_session(Vector3.BACK)
	isopod.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	await _step_physics(50)
	var drips := get_nodes_in_group(AcidMossPuddle.GROUP).filter(func(node: Node) -> bool: return (node as AcidMossPuddle).is_drip)
	_assert(drips.size() >= 3, "An Isopod rolling through sludge drips a trail (%d)" % drips.size())
	isopod.queue_free()

	var dry := await _measure_charge(arena, Vector3(10, 0, -12))
	puddle.global_position = Vector3(-10, 0, -1.5)
	var wet := await _measure_charge(arena, Vector3(-10, 0, -12))
	_assert(wet > dry + 2.0, "A Weed-Wacker skids past its lane on sludge (%.1f m, dry %.1f m)" % [wet, dry])
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(6, 3, 1)
	wall.add_child(shape)
	wall.position = Vector3(-10, 1.5, 2.6)
	arena.add_child(wall)
	var crashes: Array[int] = [0]
	await _measure_charge(arena, Vector3(-10, 0, -12), crashes)
	_assert(crashes[0] == 1, "Skidding into a wall counts as a crash")
	wall.queue_free()
	puddle.queue_free()
	await _step_physics(2)


func _measure_charge(arena: Node3D, from: Vector3, crashes: Array[int] = [0]) -> float:
	var ww := _spawn("weed_wacker/weed_wacker", arena, from)
	await _step_physics(2)
	ww.state_machine.state_changed.connect(func(_f: StringName, to: StringName) -> void:
		if to == &"WallCrash_Impact":
			crashes[0] += 1
	)
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.BACK}, true)
	await _step_physics(110)
	var travelled := ww.global_position.z - from.z
	ww.queue_free()
	return travelled


func _test_panic(arena: Node3D, player: Node3D) -> void:
	player.position = Vector3(0, 0, 3)
	var spitter := _spawn("mulch_spitter/mulch_spitter", arena, Vector3.ZERO) as MulchSpitterEnemy
	var globs: Array[SludgeGlobProjectile] = []
	spitter.projectile_launched.connect(func(glob: SludgeGlobProjectile) -> void: globs.append(glob))
	await _step_physics(2)
	spitter.shatter_dome()
	spitter.state_machine.transition_to(&"Move_GroundedHobble", {}, true)
	await _step_physics(3)
	_assert_eq(spitter.state_machine.get_current_state_name(), &"Panic_Splash", "Broken dome and a close player: panic splash")
	await _step_physics(36)
	_assert_eq(globs.size(), 3, "It throws three small globs")
	await _step_physics(60)
	player.position = Vector3(0, 0, 14)
	spitter.sensor.set_target(player, true)
	spitter.start_attack_cooldown(0.0)
	var before := spitter.global_position.distance_to(player.position)
	await _step_physics(150)
	_assert(spitter.global_position.distance_to(player.position) < before - 1.5, "It limps towards the player")
	_assert_eq(globs.size(), 3, "It no longer lobs from afar")
	_assert(get_nodes_in_group(AcidMossPuddle.GROUP).any(func(node: Node) -> bool: return (node as AcidMossPuddle).is_drip), "It leaks a trail")
	spitter.queue_free()
	for puddle in get_nodes_in_group(AcidMossPuddle.GROUP):
		puddle.queue_free()
	await _step_physics(2)


func _test_shared_aim(arena: Node3D, player: Node3D) -> void:
	player.position = Vector3(0, 0, 8)
	var first := _spawn("mulch_spitter/mulch_spitter", arena, Vector3(-2, 0, 0)) as MulchSpitterEnemy
	var second := _spawn("mulch_spitter/mulch_spitter", arena, Vector3(2, 0, 0)) as MulchSpitterEnemy
	await _step_physics(4)
	first.state_machine.transition_to(&"Attack_Windup", {}, true)
	second.state_machine.transition_to(&"Attack_Windup", {}, true)
	await _step_physics(10)
	var gap := first.ai.claimed_spot.distance_to(second.ai.claimed_spot)
	_assert(gap >= 2.0 * 1.4, "Two spitters aim at different spots (%.1f m apart)" % gap)
	_assert(minf(first.ai.claimed_spot.distance_to(player.position), second.ai.claimed_spot.distance_to(player.position)) < 0.5, "One of them still aims at the player")
	first.queue_free()
	second.queue_free()


## Looping over freed enemies once froze the whole game here; a hang means it is back.
func _test_enemies_freed_on_gold(arena: Node3D) -> void:
	var attack := load("res://resources/enemies/mulch_spitter/mulch_spitter_lob.tres") as MulchSpitterAttackData
	var at := Vector3(60.0, 0.0, 60.0)
	var puddle := AcidMossPuddle.spawn(arena, at, attack, 2.0, 30.0, true)
	var enemies: Array[EnemyBase] = []
	for i in range(3):
		enemies.append(_spawn("compactor/compactor", arena, at + Vector3(i * 0.4, 0.0, 0.0)))
	await _step_physics(2)
	_assert_eq(puddle._slowed_enemies.size(), 3, "Three enemies stuck in a gold puddle")
	for enemy in enemies:
		enemy.queue_free()
	await _step_physics(2)
	puddle.queue_free()
	await _step_physics(2)
	_assert(not is_instance_valid(puddle), "The puddle goes away after its enemies were removed")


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
