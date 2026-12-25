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
	player_hurtbox.name = "Hurtbox3D"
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

	# 1. Verify all 13 animations exist
	var expected_clips: Array[StringName] = [
		&"Idle",
		&"Move_Walk",
		&"Charge_Windup",
		&"Charge_Run",
		&"Charge_Brake",
		&"WallCrash_Impact",
		&"WallCrash_StunLoop",
		&"WallCrash_Recover",
		&"Saw_Wedged",
		&"Spin_Windup",
		&"Spin_Attack",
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

	ww.queue_free()
	await _test_rework(arena, player, player_hits, packed)
	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL WEED-WACKER TESTS PASSED ===")
		quit(0)
	else:
		print("=== WEED-WACKER TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  FAIL: ", f)
		quit(1)


func _spawn(arena: Node3D, packed: PackedScene, at: Vector3) -> EnemyBase:
	var e := packed.instantiate() as EnemyBase
	arena.add_child(e)
	e.global_position = at
	return e


func _test_rework(arena: Node3D, player: Node3D, player_hits: Array[HitData], packed: PackedScene) -> void:
	print("-- rework: mowing, steering, wedged saw, spin")
	var compactor_scene: PackedScene = load("res://scenes/enemies/compactor/compactor.tscn")
	player.position = Vector3(0, 0, 40)
	await _step_physics(3)

	# Plain charge throws a Compactor but does not win the fight for the player.
	var ww := _spawn(arena, packed, Vector3(-20, 0, 0)) as WeedWackerEnemy
	var victim := _spawn(arena, compactor_scene, Vector3(-16, 0, 0))
	CompactorScrapPile.drop(arena, Vector3(-11, 0, 0))
	var near_scrap := _spawn(arena, compactor_scene, Vector3(-11, 0, 1.9))
	await _step_physics(3)
	var after_mow: Array[float] = []
	ww.ally_mowed.connect(func(e: EnemyBase) -> void: after_mow.append(e.health.current_health))
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(45)
	_assert(not after_mow.is_empty() and is_equal_approx(after_mow[0], 25.0), "The charge mows a Compactor for 10 %s" % str(after_mow))
	_assert(absf(victim.global_position.z) + absf(victim.global_position.x + 16.0) > 1.0, "It is thrown aside")
	_assert(ww.global_position.x > -12.5, "Allies do not stop the charge (x=%.1f)" % ww.global_position.x)
	_assert(get_nodes_in_group(CompactorScrapPile.GROUP).is_empty(), "Scrap in the way is shredded")
	_assert(near_scrap.health.current_health < 35.0, "Shrapnel hurts enemies beside it")
	ww.queue_free(); victim.queue_free(); near_scrap.queue_free()
	await _step_physics(2)

	# A heavy hit from the side takes the charge over.
	ww = _spawn(arena, packed, Vector3(-20, 0, 10)) as WeedWackerEnemy
	await _step_physics(3)
	var taken: Array[Vector3] = []
	ww.charge_taken_over.connect(func(d: Vector3) -> void: taken.append(d))
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(5)
	ww.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player))
	_assert(taken.size() == 1 and absf(rad_to_deg(Vector3.RIGHT.angle_to(taken[0])) - 38.0) < 0.5, "A heavy hit bends the charge 38 degrees and takes it over")
	_assert(ww.is_out_of_control, "It can now fall into a crusher pit")
	victim = _spawn(arena, compactor_scene, ww.global_position + taken[0] * 4.0)
	var hits_before := player_hits.size()
	player.position = ww.global_position + taken[0] * 2.5
	await _step_physics(30)
	_assert_eq(player_hits.size(), hits_before, "A steered saw does not hurt the player")
	_assert(is_equal_approx(victim.health.current_health, 9.0), "A steered saw hits enemies for 26 (%.1f left)" % victim.health.current_health)
	await _step_physics(80)
	_assert(not ww.is_out_of_control and (ww.collision_mask & 4) != 0, "Control and collisions return after the charge")
	ww.queue_free(); victim.queue_free()
	player.position = Vector3(0, 0, 40)
	await _step_physics(2)

	# Light hits add up; enemies cannot steer.
	ww = _spawn(arena, packed, Vector3(-20, 0, 10)) as WeedWackerEnemy
	await _step_physics(3)
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	ww.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, arena))
	_assert(not ww.is_out_of_control, "Only the player can steer")
	ww.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.LIGHT, 8.0, Vector3.BACK, player))
	_assert(not ww.is_out_of_control, "One light hit only nudges")
	ww.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.LIGHT, 8.0, Vector3.BACK, player))
	_assert(ww.is_out_of_control, "Two light hits take it over")
	ww.queue_free()
	await _step_physics(2)

	# Steered into a crusher pit.
	var pit := (load("res://scenes/environment/floor1/crusher_pit.tscn") as PackedScene).instantiate() as Node3D
	arena.add_child(pit)
	pit.global_position = Vector3(-14, 0, 14)
	ww = _spawn(arena, packed, Vector3(-20, 0, 14)) as WeedWackerEnemy
	await _step_physics(3)
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(45)
	_assert(not ww.health.is_dead, "Its own charge crosses the pit")
	ww.global_position = Vector3(-20, 0, 14)
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(38.0))}, true)
	ww.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player))
	await _step_physics(45)
	_assert(ww.health.is_dead, "A steered charge is crushed by the pit")
	ww.queue_free(); pit.queue_free()
	await _step_physics(2)

	# A Care-Pod's thorn bush is ploughed through and does not shorten the lane.
	ww = _spawn(arena, packed, Vector3(-20, 0, -14)) as WeedWackerEnemy
	var bush := ThornBush.grow(arena, Vector3(-15, 0, -14))
	await _step_physics(3)
	_assert(ww.measure_charge(Vector3.RIGHT) > 10.9, "A thorn bush does not shorten the lane")
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(40)
	_assert(not is_instance_valid(bush), "The charge tramples the bush")
	_assert_eq(ww.state_machine.get_current_state_name(), &"Charge_Run", "The bush does not stop it")
	_assert(ww.global_position.x > -14.0, "It runs on past the bush (x=%.1f)" % ww.global_position.x)
	ww.queue_free()
	await _step_physics(2)

	# Lane length, wedged saw and spin on a trash cube.
	var cube := StaticBody3D.new()
	cube.add_to_group(&"cover")
	var cube_shape := CollisionShape3D.new()
	cube_shape.shape = BoxShape3D.new()
	(cube_shape.shape as BoxShape3D).size = Vector3(1.8, 2.4, 1.8)
	cube.add_child(cube_shape)
	arena.add_child(cube)
	cube.global_position = Vector3(-14, 1.2, 18)
	ww = _spawn(arena, packed, Vector3(-20, 0, 18)) as WeedWackerEnemy
	await _step_physics(3)
	_assert(absf(ww.measure_charge(Vector3.RIGHT) - 4.6) < 0.1, "The lane ends at the cube (%.2f m)" % ww.measure_charge(Vector3.RIGHT))
	_assert(is_equal_approx(ww.measure_charge(Vector3.LEFT), 11.0) or ww.measure_charge(Vector3.LEFT) > 10.0, "An open lane is full length")
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(60)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Saw_Wedged", "A trash cube wedges the saw")
	_assert(ww.health.damage_multiplier > 1.3, "Wedged: bonus damage")
	player.position = ww.global_position + Vector3(-2.0, 0, 0)
	hits_before = player_hits.size()
	await _step_physics(90)
	_assert_eq(ww.state_machine.get_current_state_name(), &"Spin_Windup", "It rips free with a spin")
	_assert_eq(player_hits.size(), hits_before, "The disc warns first")
	await _step_physics(40)
	_assert_eq(player_hits.size(), hits_before + 1, "The spin hits once")
	await _step_physics(30)
	_assert(absf(ww.model_root.rotation.y) < 0.01 and is_equal_approx(ww.health.damage_multiplier, 1.0), "The spin leaves the model straight and the bonus cleared")
	ww.state_machine.transition_to(&"Spin_Windup", {}, true)
	ww.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player))
	_assert_eq(ww.state_machine.get_current_state_name(), &"WallCrash_StunLoop", "A heavy hit breaks the spin")
	ww.queue_free()

	# Effects: the blade is a real bone, everything it spawns goes away, and removal mid-charge is safe.
	await _step_physics(300)
	var before := arena.get_child_count()
	ww = _spawn(arena, packed, Vector3(-20, 0, 24)) as WeedWackerEnemy
	await _step_physics(3)
	_assert(ww.vfx.bone_position(&"Saw_Blade").distance_to(ww.global_position + Vector3(0.0, 0.85, 0.0)) > 0.3, "The effects follow the model's saw blade")
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(20)
	_assert(arena.get_child_count() > before + 5, "The charge throws sparks, grass and floor bits")
	ww.queue_free()
	await _step_physics(240)
	_assert_eq(arena.get_child_count(), before, "Removed mid-charge, its effects free themselves")
	ww = _spawn(arena, packed, Vector3(-20, 0, 24)) as WeedWackerEnemy
	await _step_physics(3)
	ww.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player))
	await _step_physics(70)
	_assert(ww.health.is_dead, "Death plays its whole sequence")
	ww.queue_free()

	# Named damage modifiers (Sap-Siphon shield, acid pools).
	var health := HealthComponent.new()
	health.initialize(100.0)
	var a := Node.new(); var b := Node.new()
	health.damage_multiplier = 1.5
	health.set_damage_modifier(a, &"shield", 0.5)
	_assert(is_equal_approx(health.damage_multiplier, 0.75), "A shield multiplies the state bonus")
	health.damage_multiplier = 1.0
	_assert(is_equal_approx(health.damage_multiplier, 0.5), "The shield survives the end of a stun")
	health.clear_damage_modifier(a)
	_assert(is_equal_approx(health.damage_multiplier, 1.0), "Nothing is left when the shield ends")
	health.set_damage_modifier(a, &"armor_melt", 1.35); health.set_damage_modifier(b, &"armor_melt", 1.35)
	_assert(is_equal_approx(health.damage_multiplier, 1.35), "Two pools do not stack")
	health.clear_damage_modifier(a)
	_assert(is_equal_approx(health.damage_multiplier, 1.35), "Still melted in the second pool")
	health.clear_damage_modifier(b)
	_assert(is_equal_approx(health.damage_multiplier, 1.0), "Clean after leaving both")
	health.free(); a.free(); b.free()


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
