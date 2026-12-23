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

	# 4. Light hit during Nova_PlantWindup does NOT cancel; a heavy hit kicks the pod away.
	pod.hurtbox.receive_hit(HitData.create(4.0, HitData.HitStrength.LIGHT, 4.0, Vector3.FORWARD, player))
	_assert_eq(pod.state_machine.get_current_state_name(), &"Nova_PlantWindup", "Light hit does not interrupt Nova_PlantWindup")

	pod.hurtbox.receive_hit(HitData.create(6.0, HitData.HitStrength.HEAVY, 10.0, Vector3.FORWARD, player, 30.0, true))
	_assert_eq(pod.state_machine.get_current_state_name(), &"Kicked", "A heavy hit kicks the hissing pod")
	_assert(not pod.danger_ring.visible, "DangerRing hides on Heavy interrupt")

	await _step_physics(40)
	pod.health.initialize(45.0)
	nova_batches.clear()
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

	await _test_second_nova(arena, pod, player, nova_batches)
	await _test_kick(arena, player, player_hits)
	await _test_steam_out(arena, player)
	await _test_sprout(arena, player)
	await _test_rooting_seeds(arena, player)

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


func _spawn(arena: Node3D, at: Vector3) -> CarePodEnemy:
	var pod := (load("res://scenes/enemies/care_pod/care_pod.tscn") as PackedScene).instantiate() as CarePodEnemy
	pod.position = at
	arena.add_child(pod)
	return pod


func _count_lanes(arena: Node3D) -> int:
	var count := 0
	for child in arena.get_children():
		var mi := child as MeshInstance3D
		if mi != null and mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == CentipedeFx.LANE_SHADER:
			count += 1
	return count


func _test_second_nova(arena: Node3D, pod: CarePodEnemy, player: Node3D, batches: Array[int]) -> void:
	player.position = Vector3(0, 0, 9.0)
	pod.global_position = Vector3.ZERO
	pod.health.current_health = pod.health.max_health * 0.4
	batches.clear()
	pod.state_machine.transition_to(&"Nova_PlantWindup", {}, true)
	await _step_physics(4)
	_assert_eq(_count_lanes(arena), 6, "The six seed lines are drawn on the floor")
	await _step_physics(56)
	_assert_eq(batches.size(), 1, "The second nova has not fired yet")
	_assert_eq(_count_lanes(arena), 6, "The second nova draws its own six lines")
	await _step_physics(36)
	_assert_eq(batches.size(), 2, "Below half health a second nova follows")
	var first := pod.get_nova_directions()
	var second := pod.get_nova_directions(pod.nova_attack.second_nova_turn_degrees)
	_assert(is_equal_approx(rad_to_deg(first[0].angle_to(second[0])), 30.0), "It covers the gaps of the first one")
	pod.health.initialize(45.0)


func _test_kick(arena: Node3D, player: Node3D, player_hits: Array[HitData]) -> void:
	player.position = Vector3(-12, 0, 10)
	var pod := _spawn(arena, Vector3(-12, 0, 8))
	var victim := _spawn(arena, Vector3(-12, 0, 4))
	await _step_physics(2)
	victim.process_mode = Node.PROCESS_MODE_DISABLED
	player_hits.clear()
	var popped: Array[int] = []
	pod.kicked_nova_popped.connect(func(victims: Array[EnemyBase]) -> void: popped.append(victims.size()))
	pod.state_machine.transition_to(&"Nova_PlantWindup", {}, true)
	await _step_physics(3)
	# More than its whole health: it must still fly and only fall apart after its nova went off.
	pod.hurtbox.receive_hit(HitData.create(80.0, HitData.HitStrength.HEAVY, 9.0, Vector3.FORWARD, player, 65.0))
	_assert_eq(pod.state_machine.get_current_state_name(), &"Kicked", "Even a killing blow launches the pod first")
	_assert(not pod.health.is_dead and pod.is_out_of_control, "It is alive and a crusher pit may take it")
	await _step_physics(45)
	_assert_eq(popped, [1] as Array[int], "Its nova pops on the enemy it hits")
	_assert(victim.health.current_health <= victim.health.max_health - 26.0, "The pop hurts that enemy")
	_assert(pod.health.is_dead, "The rest of the killing blow lands with it")
	_assert(player_hits.is_empty(), "The kicked nova never hurts the player")
	victim.queue_free()

	var light := _spawn(arena, Vector3(-12, 0, 8))
	await _step_physics(2)
	light.state_machine.transition_to(&"Nova_PlantWindup", {}, true)
	for poise: float in [8.0, 9.0, 5.0]:
		_assert_eq(light.state_machine.get_current_state_name(), &"Nova_PlantWindup", "Not enough light hits yet")
		light.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.LIGHT, 3.0, Vector3.FORWARD, player, poise))
	_assert_eq(light.state_machine.get_current_state_name(), &"Kicked", "Three of Briar Rose's light hits launch it too")
	await _step_physics(45)
	_assert_eq(light.state_machine.get_current_state_name(), &"Steam_Out", "A surviving pod sits open after its pop")
	_assert(not light.hurtbox.invulnerable and light.health.damage_multiplier > 1.0, "It can be hit, for bonus damage")
	light.queue_free()


func _test_steam_out(arena: Node3D, player: Node3D) -> void:
	var pod := _spawn(arena, Vector3(12, 0, 0))
	player.position = Vector3(12, 0, 1.5)
	await _step_physics(2)
	pod.start_attack_cooldown(60.0)
	var hops := 0
	var last: StringName = &""
	for _i in range(600):
		await physics_frame
		player.position = Vector3(pod.global_position.x * 0.9, 0, pod.global_position.z * 0.9 + 1.0)
		var state := pod.state_machine.get_current_state_name()
		if state == &"Hop_AirLoop" and last != state:
			hops += 1
		last = state
		if state == &"Steam_Out":
			break
	_assert_eq(last, &"Steam_Out", "Chasing it runs it out of steam")
	_assert_eq(hops, 3, "That takes three hops")
	pod.hurtbox.receive_hit(HitData.create(4.0, HitData.HitStrength.HEAVY, 4.0, Vector3.FORWARD, player))
	await _step_physics(40)
	_assert_eq(pod.state_machine.get_current_state_name(), &"Steam_Out", "Hits do not wake it early")
	await _step_physics(40)
	_assert(is_equal_approx(pod.health.damage_multiplier, 1.0), "The opening ends after 1.2 s")
	pod.queue_free()


func _clear_bushes() -> void:
	for node in get_nodes_in_group(ThornBush.GROUP):
		node.queue_free()
	await _step_physics(2)


func _test_rooting_seeds(arena: Node3D, player: Node3D) -> void:
	await _step_physics(150) # let seeds of earlier tests finish
	await _clear_bushes()
	player.position = Vector3(-14, 0, -8)
	var pod := _spawn(arena, Vector3(-14, 0, -14))
	await _step_physics(2)
	pod.state_machine.transition_to(&"Nova_PlantWindup", {}, true)
	var spots := pod.get_root_spots()
	_assert_eq(spots.size(), 2, "Every nova plants two seeds")
	_assert(spots.all(func(at: Vector3) -> bool: return at.distance_to(pod.global_position) > 6.0), "They root behind the player")
	# A Compactor stands on one of the spots.
	var victim := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as EnemyBase
	victim.position = spots[1]
	arena.add_child(victim)
	victim.process_mode = Node.PROCESS_MODE_DISABLED
	await _step_physics(190)
	var bushes := get_nodes_in_group(ThornBush.GROUP)
	_assert(bushes.any(func(node: Node) -> bool: return (node as Node3D).global_position.distance_to(spots[0]) < 0.3), "A bush stands exactly where the floor was marked")
	_assert(victim.health.current_health < victim.health.max_health, "The thorns hurt an enemy standing there")
	victim.queue_free()
	pod.queue_free()
	await _clear_bushes()
	for i in range(ThornBush.MAX_BUSHES + 2):
		ThornBush.grow(arena, Vector3(-20 + i * 2.0, 0, 18))
		await _step_physics(1)
	await _step_physics(40)
	_assert_eq(get_nodes_in_group(ThornBush.GROUP).size(), ThornBush.MAX_BUSHES, "Too many bushes: the oldest wither")
	await _clear_bushes()


func _test_sprout(arena: Node3D, player: Node3D) -> void:
	await _step_physics(150)
	await _clear_bushes()
	player.position = Vector3(12, 0, -8)
	var pod := _spawn(arena, Vector3(12, 0, 8))
	CompactorScrapPile.drop(arena, Vector3(12, 0, 5))
	await _step_physics(2)
	pod.rotation.y = 0.0
	pod.spawn_thorn_seed_nova()
	await _step_physics(45)
	var bushes := get_nodes_in_group(ThornBush.GROUP)
	_assert(bushes.size() == 1 and get_nodes_in_group(CompactorScrapPile.GROUP).is_empty(), "A seed on scrap grows a thorn bush")
	if bushes.is_empty():
		return
	pod.rotation.y = 0.0
	_assert(pod.trace_clear_distance(Vector3.FORWARD, 10.0, 0.0) < 3.0, "The bush blocks the next seed line")
	var hurtbox := (bushes[0] as Node).find_children("*", "Area3D", true, false)[0] as Hurtbox3D
	hurtbox.receive_hit(HitData.create(1.0))
	await _step_physics(2)
	_assert(get_nodes_in_group(ThornBush.GROUP).is_empty(), "One hit breaks it")
	pod.queue_free()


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
