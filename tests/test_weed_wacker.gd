extends SceneTree
## Headless integration test suite for Enemy 02: The Weed-Wacker.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path forest-return --script res://tests/test_weed_wacker.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Weed-Wacker Verification Suite ===")

	var arena := Node3D.new()
	root.add_child(arena)

	# Static floor (World layer = 1)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60, 1, 60)
	floor_shape.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)

	# North wall at Z = -6 for WallCrash testing (World layer = 1)
	var wall_body := StaticBody3D.new()
	wall_body.collision_layer = 1
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(16, 4, 1)
	wall_shape.shape = wall_box
	wall_body.position = Vector3(0, 2.0, -6.0)
	wall_body.add_child(wall_shape)
	arena.add_child(wall_body)

	# Mock player with Hurtbox3D on PlayerHurtbox layer (bit 16)
	var player := Node3D.new()
	player.name = "MockPlayer"
	player.add_to_group(&"player")
	player.position = Vector3(0, 0, 25.0) # Outside detection range (14m)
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

	var packed: PackedScene = load("res://scenes/enemies/weed_wacker/weed_wacker.tscn")
	_assert(packed != null, "Loaded weed_wacker.tscn")
	var ww := packed.instantiate() as WeedWackerEnemy
	_assert(ww != null, "Instantiated WeedWackerEnemy")
	arena.add_child(ww)

	await _step_physics(2)

	# 1. Verify all 10 animations exist
	var expected_clips: Array[StringName] = [
		&"Idle",
		&"Move_Walk",
		&"Charge_Windup",
		&"Charge_Run",
		&"Charge_Brake",
		&"WallCrash_Impact",
		&"WallCrash_StunLoop",
		&"WallCrash_Recover",
		&"Hit_React",
		&"Death",
	]
	for clip in expected_clips:
		_assert(ww.anim_controller.has_clip(clip), "Has animation clip: " + String(clip))

	# 2. Starts in Idle
	_assert_eq(ww.state_machine.get_current_state_name(), &"Idle", "Starts in Idle")

	# 3. Aggro outside charge range (12m < 14m detect, > 9.5m charge) -> Move_Walk
	player.position = Vector3(0, 0, 12.0)
	await _step_physics(3)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Move_Walk", "Transitions Idle -> Move_Walk on aggro")

	# 4. Additive flinch during Move_Walk does NOT break Move_Walk state
	var light_hit := HitData.create(5.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player)
	ww.hurtbox.receive_hit(light_hit)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Move_Walk", "Additive Hit_React keeps Move_Walk state active")
	_assert(ww.is_flinching(), "Additive flinch triggered during Move_Walk")

	# 5. Outcome A: Open-space charge south (+Z) -> Charge_Windup -> Charge_Run -> Charge_Brake
	ww.global_position = Vector3(0, 0, 0)
	player.position = Vector3(0, 0, 6.0)
	await _step_physics(3)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Charge_Windup", "Transitions Move_Walk -> Charge_Windup in range with LOS")
	_assert(ww.charge_rail_decal.visible, "ChargeRailDecal visible during Charge_Windup")

	# Hit during Charge_Windup should be ignored (no flinch, no interrupt)
	ww.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.HEAVY, 10.0, Vector3.BACK, player, 50.0, true))
	_assert_eq(ww.state_machine.get_current_state_name(), &"Charge_Windup", "Charge_Windup ignores heavy hit (poise)")
	_assert(not ww.is_flinching(), "Charge_Windup suppresses flinch")

	# Wait for 0.75s windup -> Charge_Run (~48 physics frames at 60Hz)
	await _step_physics(48)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Charge_Run", "Transitions Charge_Windup -> Charge_Run")
	_assert(not ww.charge_rail_decal.visible, "ChargeRailDecal hides on Charge_Run")
	_assert(ww.saw_hitbox.is_active(), "SawHitbox3D active during Charge_Run")

	# Hyper-armor test during Charge_Run
	ww.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.HEAVY, 12.0, Vector3.BACK, player, 60.0, true))
	_assert_eq(ww.state_machine.get_current_state_name(), &"Charge_Run", "Charge_Run has unstoppable hyper-armor")
	_assert(not ww.is_flinching(), "Charge_Run suppresses Hit_React flinch")

	# Let it run through the player and reach max_charge_distance (11m at 12.5m/s -> ~0.9s -> ~62 frames)
	await _step_physics(65)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Charge_Brake", "Outcome A: Open space charge transitions to Charge_Brake")
	_assert(not ww.saw_hitbox.is_active(), "SawHitbox3D deactivates on Charge_Brake")
	_assert_eq(player_hits.size(), 1, "SawHitbox3D hits player Hurtbox3D once during charge")

	# Wait for brake recovery (0.45s -> ~30 frames)
	await _step_physics(32)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Move_Walk", "Recovers from Charge_Brake -> Move_Walk")

	# 6. Outcome B: Wall-crash north (-Z into wall at Z=-6)
	ww.global_position = Vector3(0, 0, -1.0)
	ww.movement.halt_immediately()
	player.position = Vector3(5.0, 0, -4.0) # Out of the way to the side
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.FORWARD}, true)
	await _step_physics(35) # ~5m to wall at 12.5m/s -> ~0.4s -> ~25 frames
	_assert_eq(ww.state_machine.get_current_state_name(), &"WallCrash_Impact", "Outcome B: Wall hit transitions Charge_Run -> WallCrash_Impact")
	_assert(not ww.saw_hitbox.is_active(), "SawHitbox3D deactivates on WallCrash_Impact")

	# Wait for 0.30s impact -> WallCrash_StunLoop
	await _step_physics(22)
	_assert_eq(ww.state_machine.get_current_state_name(), &"WallCrash_StunLoop", "Transitions WallCrash_Impact -> WallCrash_StunLoop")
	_assert(ww.health.damage_multiplier > 1.0, "Bonus vulnerability damage multiplier active during WallCrash_StunLoop")

	var hp_before := ww.health.current_health
	ww.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.MID, 4.0, Vector3.BACK, player))
	var expected_dmg := 10.0 * ww.charge_attack.stunned_damage_multiplier
	_assert(is_equal_approx(hp_before - ww.health.current_health, expected_dmg), "Stunned vulnerability multiplier boosts incoming damage")

	# Fast-forward stun (2.50s -> ~155 frames) -> WallCrash_Recover
	await _step_physics(155)
	_assert_eq(ww.state_machine.get_current_state_name(), &"WallCrash_Recover", "Transitions WallCrash_StunLoop -> WallCrash_Recover")
	_assert(is_equal_approx(ww.health.damage_multiplier, 1.0), "Damage multiplier resets after stun")

	# Wait for 0.40s recover -> Move_Walk
	await _step_physics(28)
	_assert(
		ww.state_machine.get_current_state_name() in [&"Move_Walk", &"Charge_Windup"],
		"Recovers from WallCrash_Recover -> Move_Walk"
	)

	# 7. Lethal hit during Charge_Run -> Death
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.BACK}, true)
	ww.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 10.0, Vector3.FORWARD, player))
	await _step_physics(2)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Death", "Lethal hit interrupts Charge_Run -> Death")
	_assert(ww.health.is_dead, "HealthComponent marked dead")
	_assert(not ww.saw_hitbox.is_active(), "SawHitbox3D disabled on Death")
	_assert(ww.hurtbox.invulnerable, "Hurtbox3D invulnerable on Death")

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL WEED-WACKER TESTS PASSED ===")
		quit(0)
	else:
		print("=== WEED-WACKER TESTS FAILED (%d) ===" % _failures.size())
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
