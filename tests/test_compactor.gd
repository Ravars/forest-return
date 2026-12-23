extends SceneTree
## Headless integration test suite for Enemy 01: The Compactor.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path forest-return --script res://tests/test_compactor.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Compactor Verification Suite ===")

	var arena := Node3D.new()
	root.add_child(arena)

	# Static floor
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)

	# Mock player with Hurtbox3D on PlayerHurtbox layer (bit 16)
	var player := Node3D.new()
	player.name = "MockPlayer"
	player.add_to_group(&"player")
	player.position = Vector3(0, 0, 25) # Start outside detection range (12m)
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

	var player_hits_received: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		player_hits_received.append(hd)
	)

	# Instantiate Compactor
	var packed: PackedScene = load("res://scenes/enemies/compactor/compactor.tscn")
	_assert(packed != null, "Loaded compactor.tscn")
	var compactor := packed.instantiate() as CompactorEnemy
	_assert(compactor != null, "Instantiated CompactorEnemy")
	arena.add_child(compactor)

	await _step_physics(2)

	# 1. Verify all 8 animations exist
	var expected_clips: Array[StringName] = [
		&"Idle",
		&"Move_Roll",
		&"Attack_Telegraph",
		&"Attack_LeapBite",
		&"Attack_Recovery",
		&"Hit_React",
		&"Stagger_Knockback",
		&"Death",
	]
	for clip in expected_clips:
		_assert(compactor.anim_controller.has_clip(clip), "Has animation clip: " + String(clip))

	# 2. Verify initial Idle state
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Idle", "Starts in Idle")

	# 3. Move player into detection range -> Move_Roll
	player.position = Vector3(0, 0, 7.0)
	await _step_physics(3)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Move_Roll", "Transitions Idle -> Move_Roll on aggro")

	# 4. Move player into leap range -> Attack_Telegraph
	player.position = Vector3(0, 0, 2.2)
	await _step_physics(3)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Attack_Telegraph", "Transitions Move_Roll -> Attack_Telegraph")
	_assert(compactor.telegraph_chevron.visible, "Telegraph chevron visible during Attack_Telegraph")

	# 5. Light hit during Attack_Telegraph should NOT interrupt telegraph
	var light_hit := HitData.create(4.0, HitData.HitStrength.LIGHT, 5.0, Vector3.BACK, player, 4.0)
	compactor.hurtbox.receive_hit(light_hit)
	await _step_physics(1)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Attack_Telegraph", "Light hit does not cancel Attack_Telegraph")

	# 6. Heavy hit during Attack_Telegraph MUST cancel into Stagger_Knockback
	var heavy_hit := HitData.create(6.0, HitData.HitStrength.HEAVY, 10.0, Vector3.BACK, player, 25.0, true)
	compactor.hurtbox.receive_hit(heavy_hit)
	await _step_physics(1)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Stagger_Knockback", "Heavy hit cancels Attack_Telegraph -> Stagger_Knockback")
	_assert(not compactor.telegraph_chevron.visible, "Telegraph chevron hides on cancel")

	# Wait for stagger to finish (0.45s -> ~32 physics frames at 60Hz)
	await _step_physics(34)
	_assert(
		compactor.state_machine.get_current_state_name() in [&"Move_Roll", &"Attack_Telegraph"],
		"Recovers from Stagger_Knockback to Move_Roll / Attack_Telegraph"
	)

	# 7. Full leap-bite attack cycle and hitbox damage check
	compactor.global_position = Vector3.ZERO
	compactor.movement.halt_immediately()
	player.position = Vector3(0, 0, -1.8) # Directly in front (-Z)
	compactor.state_machine.transition_to(&"Attack_Telegraph", {}, true)
	await _step_physics(28) # > 0.40s telegraph -> enters Attack_LeapBite
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Attack_LeapBite", "Transitions Attack_Telegraph -> Attack_LeapBite")

	# Hyper-armor test during Attack_LeapBite: heavy non-lethal hit should NOT interrupt
	var mid_leap_heavy := HitData.create(4.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player, 30.0, true)
	compactor.hurtbox.receive_hit(mid_leap_heavy)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Attack_LeapBite", "Attack_LeapBite has hyper-armor against non-lethal heavy hit")

	# Step through clamp window (0.08s..0.22s) and into recovery (0.35s)
	var saw_hitbox_active := false
	for i in range(26):
		await physics_frame
		if compactor.jaw_hitbox.is_active():
			saw_hitbox_active = true
	_assert(saw_hitbox_active, "JawHitbox3D activates during mid-air clamp window")
	_assert(not compactor.jaw_hitbox.is_active(), "JawHitbox3D deactivates after clamp window")
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Attack_Recovery", "Transitions Attack_LeapBite -> Attack_Recovery")
	_assert_eq(player_hits_received.size(), 1, "JawHitbox3D hits player Hurtbox3D exactly once per lunge")

	# 8. Light hit during Attack_Recovery interrupts into Hit_React
	var recovery_light := HitData.create(3.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player, 3.0)
	compactor.hurtbox.receive_hit(recovery_light)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Hit_React", "Light hit interrupts Attack_Recovery -> Hit_React")

	# 9. Lethal hit during Attack_LeapBite forces Death and disables collisions
	compactor.state_machine.transition_to(&"Attack_LeapBite", {"lunge_direction": Vector3.FORWARD}, true)
	var lethal_hit := HitData.create(999.0, HitData.HitStrength.LIGHT, 8.0, Vector3.BACK, player)
	compactor.hurtbox.receive_hit(lethal_hit)
	await _step_physics(2)
	_assert_eq(compactor.state_machine.get_current_state_name(), &"Death", "Lethal hit interrupts Attack_LeapBite -> Death")
	_assert(compactor.health.is_dead, "HealthComponent marked dead")
	_assert(not compactor.jaw_hitbox.is_active(), "JawHitbox3D disabled on Death")
	_assert(compactor.hurtbox.invulnerable, "Hurtbox3D invulnerable on Death")

	await _test_pack_features(arena, packed, player, player_hurtbox)

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL COMPACTOR TESTS PASSED ===")
		quit(0)
	else:
		print("=== COMPACTOR TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  FAIL: ", f)
		quit(1)


func _spawn(arena: Node3D, packed: PackedScene, at: Vector3, frozen: bool = true) -> CompactorEnemy:
	var c := packed.instantiate() as CompactorEnemy
	c.position = at
	arena.add_child(c)
	if frozen:
		c.process_mode = Node.PROCESS_MODE_DISABLED
	return c


func _test_pack_features(arena: Node3D, packed: PackedScene, player: Node3D, player_hurtbox: Hurtbox3D) -> void:
	player_hurtbox.name = "Hurtbox3D"
	_assert_eq(get_nodes_in_group(CompactorScrapPile.GROUP).size(), 1, "A destroyed Compactor leaves one scrap pile")
	var pile := get_first_node_in_group(CompactorScrapPile.GROUP) as CompactorScrapPile

	# 10. Eats the scrap, grows, spits three chunks and shrinks back
	player.position = pile.global_position + Vector3(0, 0, 6.0)
	var eater := _spawn(arena, packed, pile.global_position + Vector3(1.5, 0, 0), false)
	eater.sensor.set_target(player, true)
	for i in range(90):
		await physics_frame
		if eater.state_machine.get_current_state_name() == &"Scrap_Feast":
			break
	_assert_eq(eater.state_machine.get_current_state_name(), &"Scrap_Feast", "Rolls to the scrap and eats it")
	await _step_physics(20)
	eater.hurtbox.receive_hit(HitData.create(2.0, HitData.HitStrength.LIGHT, 1.0, Vector3.RIGHT, player))
	_assert(eater.state_machine.get_current_state_name() == &"Hit_React" and not eater.is_crammed and not pile.is_claimed(), "A light hit spoils the meal")
	for i in range(200):
		await physics_frame
		if eater.is_crammed:
			break
	_assert(eater.is_crammed and eater.health.current_health > eater.stats.max_health, "Finishing the meal leaves it crammed and tougher")
	var volleys: Array = []
	eater.scrap_spat.connect(func(targets: Array) -> void: volleys.append(targets))
	var hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void: hits.append(hd))
	for i in range(200):
		await physics_frame
		if not volleys.is_empty():
			break
	_assert(volleys.size() == 1 and volleys[0].size() == 3, "Crammed Compactor spits three chunks")
	_assert(not eater.is_crammed and hits.is_empty(), "Shrinks back; nothing hurts before the chunks land")
	await _step_physics(50)
	_assert_eq(hits.size(), 1, "Standing still is hit once by the volley")
	eater.free()

	# 11. Bowling and wall slam
	player.position = Vector3(0, 0, 30)
	for node in get_nodes_in_group(CompactorScrapPile.GROUP):
		node.free()
	var ball := _spawn(arena, packed, Vector3(8, 0, 0), false)
	var pin := _spawn(arena, packed, Vector3(8, 0, -1.6))
	await _step_physics(3)
	var bowled: Array = []
	ball.bowled_into.connect(func(e: EnemyBase) -> void: bowled.append(e))
	ball.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.HEAVY, 9.0, Vector3.FORWARD, player, 30.0))
	await _step_physics(12)
	_assert(bowled == [pin] and pin.health.current_health < pin.health.max_health, "Heavy-hit Compactor bowls over another enemy once")
	pin.free()
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 3, 1)
	shape.shape = box
	wall.add_child(shape)
	arena.add_child(wall)
	wall.position = Vector3(8, 1.5, -12)
	ball.global_position = Vector3(8, 0, -10)
	ball.health.current_health = ball.health.max_health
	ball.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.HEAVY, 9.0, Vector3.FORWARD, player, 30.0))
	await _step_physics(30)
	_assert(is_equal_approx(ball.health.max_health - ball.health.current_health, 5.0 + ball.pack_data.wall_damage), "Hitting a wall costs extra health once")

	# 12. Missed bite plants the jaws
	ball.global_position = Vector3(8, 0, 0)
	ball.state_machine.transition_to(&"Attack_LeapBite", {"lunge_direction": Vector3.FORWARD}, true)
	await _step_physics(26)
	_assert(ball.state_machine.get_current_state_name() == &"Attack_Recovery" and ball.health.damage_multiplier > 1.0, "A missed bite leaves it stuck and vulnerable")
	await _step_physics(56)
	_assert(is_equal_approx(ball.health.damage_multiplier, 1.0) and ball.model_root.rotation.is_zero_approx(), "It pulls free and recovers")

	# 13. Killed while crammed: hurts its friends, leaves no scrap
	ball.cram()
	var friend := _spawn(arena, packed, ball.global_position + Vector3(1.5, 0, 0))
	await _step_physics(2)
	ball.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 1.0, Vector3.FORWARD, player))
	_assert(friend.health.current_health < friend.health.max_health, "Crammed Compactor bursts among its friends")
	_assert(get_nodes_in_group(CompactorScrapPile.GROUP).is_empty(), "and leaves no scrap to eat")
	ball.free()
	friend.free()

	# 14. A pack takes turns
	player.position = Vector3.ZERO
	var pack: Array[CompactorEnemy] = []
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		pack.append(_spawn(arena, packed, Vector3(cos(angle), 0, sin(angle)) * 3.5, false))
	var most := 0
	var attacked := {}
	for f in range(600):
		await physics_frame
		var now := 0
		for c in pack:
			if c.state_machine.get_current_state_name() in CompactorAIController.ATTACK_STATES:
				now += 1
				attacked[c] = true
		most = maxi(most, now)
	_assert(most >= 1 and most <= pack[0].pack_data.max_attackers, "Never more than two attack at once (most %d)" % most)
	_assert_eq(attacked.size(), 5, "Everyone gets a turn within ten seconds")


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
