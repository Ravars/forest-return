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

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL COMPACTOR TESTS PASSED ===")
		quit(0)
	else:
		print("=== COMPACTOR TESTS FAILED (%d) ===" % _failures.size())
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
