extends SceneTree
## Headless integration test suite for Enemy 04: The Scrap-Isopod.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path forest-return --script res://tests/test_scrap_isopod.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Scrap-Isopod Verification Suite ===")

	var arena := Node3D.new()
	root.add_child(arena)

	# Static floor
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40, 1, 40)
	floor_shape.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)

	# North wall at Z = -5 and South wall at Z = +5 for clean 2-bounce pinball test
	for z_pos in [-5.0, 5.0]:
		var wall := StaticBody3D.new()
		wall.collision_layer = 1
		var wshape := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(20, 4, 1)
		wshape.shape = wbox
		wall.position = Vector3(0, 2.0, z_pos)
		wall.add_child(wshape)
		arena.add_child(wall)

	# Mock player with Hurtbox3D on PlayerHurtbox layer (bit 16)
	var player := Node3D.new()
	player.name = "MockPlayer"
	player.add_to_group(&"player")
	player.position = Vector3(20.0, 0, 0) # Start outside detection range (13m)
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

	var packed: PackedScene = load("res://scenes/enemies/scrap_isopod/scrap_isopod.tscn")
	_assert(packed != null, "Loaded scrap_isopod.tscn")
	var isopod := packed.instantiate() as ScrapIsopodEnemy
	_assert(isopod != null, "Instantiated ScrapIsopodEnemy")
	arena.add_child(isopod)

	var deflect_events: Array[HitData] = []
	var crack_events: Array[bool] = []
	var bounce_events: Array[int] = []
	isopod.hit_deflected_clang.connect(func(hd: HitData) -> void:
		deflect_events.append(hd)
	)
	isopod.shell_cracked.connect(func() -> void:
		crack_events.append(true)
	)
	isopod.wall_bounced.connect(func(bcount: int, _dir: Vector3) -> void:
		bounce_events.append(bcount)
	)

	await _step_physics(2)

	# 1. Verify all 10 ScrapIsopod animations exist
	var expected_clips: Array[StringName] = [
		&"Idle",
		&"Move_Skitter",
		&"Curl_Enter",
		&"Roll_ChargeWindup",
		&"Roll_AttackLoop",
		&"Roll_WallBounce",
		&"Roll_Deflect",
		&"Uncurl_DizzyLoop",
		&"Hit_React",
		&"Death",
	]
	for clip in expected_clips:
		_assert(isopod.anim_controller.has_clip(clip), "Has animation clip: " + String(clip))

	# 2. Starts in Idle
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Idle", "Starts in Idle")

	# 3. Aggro outside curl range (11m < 13m detect, > 8.5m trigger) -> Move_Skitter
	player.position = Vector3(11.0, 0, 0)
	await _step_physics(3)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Move_Skitter", "Transitions Idle -> Move_Skitter on aggro")

	# 4. Uncurled light hit -> takes normal damage & enters Hit_React
	var hp_start := isopod.health.current_health
	isopod.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.LIGHT, 4.0, Vector3.LEFT, player))
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Hit_React", "Uncurled light hit triggers Hit_React")
	_assert(is_equal_approx(isopod.health.current_health, hp_start - 5.0), "Uncurled light hit deals normal damage")
	await _step_physics(16)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Move_Skitter", "Recovers from Hit_React -> Move_Skitter")

	# 5. Curl_Enter -> Roll_ChargeWindup -> Roll_AttackLoop (after post-Hit_React state delay)
	isopod.global_position = Vector3(0, 0, 0)
	isopod.movement.halt_immediately()
	player.position = Vector3(0, 0, -8.0) # North (-Z), beyond slam range
	await _step_physics(3)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Move_Skitter", "Respects state_transition_delay after Hit_React before curling")
	await _step_physics(52) # > 0.80s state_transition_delay
	isopod.global_position = Vector3(0, 0, 0)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Curl_Enter", "In range transitions Move_Skitter -> Curl_Enter after delay")

	# Wait 0.45s curl_enter -> Roll_ChargeWindup (~30 frames)
	await _step_physics(30)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Roll_ChargeWindup", "Transitions Curl_Enter -> Roll_ChargeWindup")
	_assert(isopod.is_curled_armored, "Armor deflection active in Roll_ChargeWindup")

	# Move player out of the roll corridor so we can cleanly test deflection & 2 bounces
	player.position = Vector3(8.0, 0, 0)

	# Wait 0.35s windup -> Roll_AttackLoop (~24 frames)
	await _step_physics(24)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Roll_AttackLoop", "Transitions Roll_ChargeWindup -> Roll_AttackLoop")
	_assert(isopod.roll_hitbox.is_active(), "RollHitbox3D active during Roll_AttackLoop")

	# 6. Frontal light hit during Roll_AttackLoop -> Deflected into Roll_Deflect with zero damage!
	_assert(isopod.vfx._spin.visible, "Motion-blur shell visible while rolling")
	var hp_before_deflect := isopod.health.current_health
	# Isopod is rolling toward -Z (forward = (0,0,-1)), so a frontal hit pushes it toward +Z (knockback_direction = BACK)
	isopod.hurtbox.receive_hit(HitData.create(8.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player))
	_assert_eq(deflect_events.size(), 1, "Frontal light hit triggers hit_deflected_clang")
	_assert(is_equal_approx(isopod.health.current_health, hp_before_deflect), "Deflected frontal hit deals 0 damage")
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Roll_Deflect", "Deflected hit transitions Roll_AttackLoop -> Roll_Deflect")

	_assert(isopod.is_batted and isopod.active_roll_direction.dot(Vector3.BACK) > 0.99, "Frontal light hit bats the ball away from the player")

	# Wait 0.20s deflect -> resumes Roll_AttackLoop (~14 frames)
	await _step_physics(15)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Roll_AttackLoop", "Resumes Roll_AttackLoop after Roll_Deflect")

	_assert(not isopod.roll_hitbox.is_active(), "Batted ball cannot hurt the player")

	# 7. Pinball Bounce #1 (North wall at Z=-5) -> Roll_WallBounce -> Roll_AttackLoop -> Bounce #2 (South wall at Z=+5) -> Uncurl_DizzyLoop
	var saw_wall_bounce := false
	var saw_dizzy := false
	for _i in range(260):
		await physics_frame
		var st := isopod.state_machine.get_current_state_name()
		if st == &"Roll_WallBounce":
			saw_wall_bounce = true
		if st == &"Uncurl_DizzyLoop":
			saw_dizzy = true
			break
	_assert(saw_wall_bounce, "Entered Roll_WallBounce on wall collision")
	_assert(bounce_events == [1, 2, 3], "Three wall hits, the third one crashes it")
	_assert(saw_dizzy, "Transitioned to Uncurl_DizzyLoop after the last wall hit")
	_assert(not isopod.is_curled_armored, "Armor off during Uncurl_DizzyLoop")
	_assert(isopod.health.damage_multiplier > 1.0, "Exposed underbelly damage multiplier active in Uncurl_DizzyLoop")

	# Exposed damage test
	var hp_before_dizzy := isopod.health.current_health
	isopod.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.MID, 4.0, Vector3.BACK, player))
	_assert(
		is_equal_approx(hp_before_dizzy - isopod.health.current_health, 10.0 * isopod.roll_attack.dizzy_damage_multiplier),
		"Exposed underbelly takes boosted damage during Uncurl_DizzyLoop"
	)

	# Wait 1.50s dizzy -> Move_Skitter (~95 frames)
	await _step_physics(96)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Move_Skitter", "Recovers from Uncurl_DizzyLoop -> Move_Skitter")
	_assert(is_equal_approx(isopod.health.damage_multiplier, 1.0), "Damage multiplier resets after dizzy window")

	# 8. Strong / Heavy hit mid-roll cracks shell immediately into Uncurl_DizzyLoop!
	isopod.global_position = Vector3.ZERO
	isopod.reset_roll_session(Vector3.FORWARD)
	isopod.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	isopod.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.HEAVY, 10.0, Vector3.BACK, player, 30.0, true))
	_assert_eq(crack_events.size(), 1, "Strong/Heavy hit emits shell_cracked")
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Uncurl_DizzyLoop", "Strong/Heavy hit cracks rolling shell -> Uncurl_DizzyLoop")

	# 8b. Batted into another enemy: hurts it and stuns the isopod
	var dummy := packed.instantiate() as ScrapIsopodEnemy
	arena.add_child(dummy)
	await _step_physics(2)
	dummy.process_mode = Node.PROCESS_MODE_DISABLED
	dummy.global_position = Vector3(0, 0, 3.0)
	isopod.global_position = Vector3.ZERO
	isopod.reset_roll_session(Vector3.FORWARD)
	isopod.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	isopod.hurtbox.receive_hit(HitData.create(8.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player))
	await _step_physics(40)
	_assert(is_equal_approx(dummy.health.max_health - dummy.health.current_health, isopod.roll_attack.batted_damage), "Batted ball damages the enemy it hits")
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Uncurl_DizzyLoop", "Hitting an enemy flips the isopod open")
	dummy.free()

	# 8c. Shell Slam at close range
	isopod.global_position = Vector3.ZERO
	isopod.movement.halt_immediately()
	player.position = Vector3(2.0, 0, 0)
	isopod.state_machine.transition_to(&"Move_Skitter", {}, true)
	isopod._attack_cooldown_remaining = 0.0
	isopod._state_delay_remaining = 0.0
	var slam_hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void: slam_hits.append(hd))
	player_hurtbox.name = "Hurtbox3D"
	await _step_physics(2)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Slam_Windup", "Close player triggers Shell Slam instead of a roll")
	await _step_physics(48)
	_assert(slam_hits.is_empty(), "Slam telegraph gives over 0.8s before any damage")
	await _step_physics(10)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Slam_Land", "Slam lands")
	_assert_eq(slam_hits.size(), 1, "Slam hits a player who stayed inside the disc once")
	_assert(is_zero_approx(isopod.model_root.position.y), "Model is back on the floor after the hop")

	# 8d. The drawn route is the real one, and a bank shot exists between the walls
	var legs := ScrapIsopodRoute.trace(isopod, Vector3.ZERO, Vector3(1, 0, -1).normalized())
	_assert(legs.size() == 2 and legs[1]["direction"].distance_to(Vector3(1, 0, 1).normalized()) < 0.05, "Route predicts the ricochet")
	_assert(ScrapIsopodRoute.find_bank_shot(isopod, Vector3.ZERO, Vector3(5, 0, 0)) != Vector3.ZERO, "Finds a bank shot off the walls")

	# 9. Lethal hit -> Death
	isopod.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player))
	await _step_physics(2)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Death", "Lethal hit transitions to Death")
	_assert(isopod.health.is_dead, "HealthComponent marked dead")
	_assert(not isopod.roll_hitbox.is_active(), "RollHitbox3D disabled on Death")
	_assert(isopod.hurtbox.invulnerable, "Hurtbox3D invulnerable on Death")

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL SCRAP-ISOPOD TESTS PASSED ===")
		quit(0)
	else:
		print("=== SCRAP-ISOPOD TESTS FAILED (%d) ===" % _failures.size())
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
