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
	await _step_physics(35)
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

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL MULCH-SPITTER TESTS PASSED ===")
		quit(0)
	else:
		print("=== MULCH-SPITTER TESTS FAILED (%d) ===" % _failures.size())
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
