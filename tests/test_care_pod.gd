extends SceneTree
## Headless integration test suite for Enemy 05: The Care-Pod.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path forest-return --script res://tests/test_care_pod.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Care-Pod Verification Suite ===")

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
	ph_box.size = Vector3(1.4, 1.8, 1.4)
	ph_shape.shape = ph_box
	ph_shape.position = Vector3(0, 0.9, 0)
	player_hurtbox.add_child(ph_shape)
	player.add_child(player_hurtbox)

	var player_hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		player_hits.append(hd)
	)

	var packed: PackedScene = load("res://scenes/enemies/care_pod/care_pod.tscn")
	_assert(packed != null, "Loaded care_pod.tscn")
	var pod := packed.instantiate() as CarePodEnemy
	_assert(pod != null, "Instantiated CarePodEnemy")
	arena.add_child(pod)

	var nova_batches: Array[int] = []
	pod.nova_fired.connect(func(seeds: Array[ThornSeedProjectile]) -> void:
		nova_batches.append(seeds.size())
	)

	await _step_physics(2)

	# 1. Verify all 9 CarePod animations exist
	var expected_clips: Array[StringName] = [
		&"Idle",
		&"Hop_Takeoff",
		&"Hop_AirLoop",
		&"Hop_Land",
		&"Nova_PlantWindup",
		&"Nova_Burst",
		&"Nova_Recovery",
		&"Hit_React",
		&"Death",
	]
	for clip in expected_clips:
		_assert(pod.anim_controller.has_clip(clip), "Has animation clip: " + String(clip))

	# 2. Starts in Idle
	_assert_eq(pod.state_machine.get_current_state_name(), &"Idle", "Starts in Idle")

	# 3. Close player triggers Hop_Takeoff -> Hop_AirLoop -> Hop_Land -> Nova_PlantWindup
	player.position = Vector3(0, 0, 2.5)
	await _step_physics(3)
	_assert_eq(pod.state_machine.get_current_state_name(), &"Hop_Takeoff", "Close player triggers Hop_Takeoff")

	var start_dist := pod.global_position.distance_to(player.position)
	var saw_airborne_arc := false
	var saw_hop_land := false
	var saw_nova_windup := false
	for _i in range(80):
		await physics_frame
		var st := pod.state_machine.get_current_state_name()
		if st == &"Hop_AirLoop" and pod.is_airborne and pod.global_position.y > 0.5:
			saw_airborne_arc = true
		if st == &"Hop_Land":
			saw_hop_land = true
		if st == &"Nova_PlantWindup":
			saw_nova_windup = true
			break

	_assert(saw_airborne_arc, "Hop_AirLoop arcs through the air with airborne mode active")
	_assert(saw_hop_land, "Transitions Hop_AirLoop -> Hop_Land")
	_assert(pod.global_position.distance_to(player.position) > start_dist + 2.0, "Hopped cleanly away from player")
	_assert(saw_nova_windup, "Hop_Land immediately transitions into Nova_PlantWindup when cooldown ready")
	_assert(pod.danger_ring.visible, "DangerRing visible during Nova_PlantWindup")

	# 4. Light hit during Nova_PlantWindup does NOT cancel; Strong/Heavy hit DOES cancel!
	pod.hurtbox.receive_hit(HitData.create(4.0, HitData.HitStrength.LIGHT, 4.0, Vector3.FORWARD, player))
	_assert_eq(pod.state_machine.get_current_state_name(), &"Nova_PlantWindup", "Light hit does not interrupt Nova_PlantWindup")

	pod.hurtbox.receive_hit(HitData.create(6.0, HitData.HitStrength.HEAVY, 10.0, Vector3.FORWARD, player, 30.0, true))
	_assert_eq(pod.state_machine.get_current_state_name(), &"Hit_React", "Strong/Heavy hit interrupts Nova_PlantWindup -> Hit_React")
	_assert(not pod.danger_ring.visible, "DangerRing hides on Heavy interrupt")

	# 5. Full Nova cycle: Nova_PlantWindup -> Nova_Burst (6 seeds!) -> Nova_Recovery -> Idle
	pod.global_position = Vector3.ZERO
	pod.movement.halt_immediately()
	pod.rotation.y = 0.0 # Facing -Z, so spoke #0 fires straight along -Z!
	player.position = Vector3(0, 0, -3.0) # Right in spoke #0's path!
	pod.state_machine.transition_to(&"Nova_PlantWindup", {}, true)
	await _step_physics(52) # 0.80s windup -> Nova_Burst
	_assert_eq(pod.state_machine.get_current_state_name(), &"Nova_Burst", "Transitions Nova_PlantWindup -> Nova_Burst")

	await _step_physics(24) # 0.35s burst -> Nova_Recovery
	_assert_eq(pod.state_machine.get_current_state_name(), &"Nova_Recovery", "Transitions Nova_Burst -> Nova_Recovery")
	_assert_eq(nova_batches.size(), 1, "Emitted nova_fired signal")
	_assert_eq(nova_batches[0], 6, "Nova_Burst spawned 6 radial ThornSeedProjectiles")

	# Wait for spoke #0 to travel 3.0m at 5.2 m/s (~0.58s -> ~40 frames) and hit player
	await _step_physics(45)
	_assert(player_hits.size() >= 1, "ThornSeedProjectile hit player Hurtbox3D")

	# 6. Lethal hit -> Death (stays grounded on floor!)
	pod.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player))
	await _step_physics(25)
	_assert_eq(pod.state_machine.get_current_state_name(), &"Death", "Lethal hit transitions to Death")
	_assert(pod.health.is_dead, "HealthComponent marked dead")
	_assert(pod.hurtbox.invulnerable, "Hurtbox3D invulnerable on Death")
	_assert(pod.global_position.y >= -0.05, "Dead Care-Pod stays grounded on floor (y=%.3f)" % pod.global_position.y)

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL CARE-POD TESTS PASSED ===")
		quit(0)
	else:
		print("=== CARE-POD TESTS FAILED (%d) ===" % _failures.size())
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
