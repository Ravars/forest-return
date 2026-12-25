extends SceneTree
## Headless verification test for 10 — The Pitcher-Mortar (Floor 2 Area Denial / Bio-Artillery).

const PITCHER_MORTAR_SCENE := "res://scenes/enemies/pitcher_mortar/pitcher_mortar.tscn"

var _failures: int = 0


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("  [PASS] ", message)
	else:
		_failures += 1
		push_error("  [FAIL] " + message)
		print("  [FAIL] ", message)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _make_floor(parent: Node) -> StaticBody3D:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	col.shape = box
	col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(col)
	parent.add_child(floor_body)
	return floor_body


func _make_dummy_player(parent: Node, pos: Vector3) -> Node3D:
	var player := Node3D.new()
	player.name = "DummyPlayer"
	player.add_to_group(&"player")
	parent.add_child(player)
	player.global_position = pos

	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	player.add_child(hc)
	hc.initialize(100.0)

	var hurtbox := Hurtbox3D.new()
	hurtbox.name = "Hurtbox3D"
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 1.8, 1.2)
	col.shape = shape
	col.position = Vector3(0.0, 0.9, 0.0)
	hurtbox.add_child(col)
	player.add_child(hurtbox)
	return player


func _run_tests() -> void:
	print("=== Running 10 — The Pitcher-Mortar Verification Suite ===")

	var arena := Node3D.new()
	arena.name = "TestArena"
	root.add_child(arena)
	_make_floor(arena)

	var packed := load(PITCHER_MORTAR_SCENE) as PackedScene
	_assert(packed != null, "Loaded pitcher_mortar.tscn")
	if packed == null:
		quit(1)
		return

	var mortar := packed.instantiate() as PitcherMortarEnemy
	arena.add_child(mortar)
	mortar.global_position = Vector3(0.0, 0.0, 0.0)
	await _step_physics(4)

	# 1. Verify all 9 PitcherMortar_* animation clips exist
	var expected_clips := [
		&"Idle", &"Aim_Turn", &"Mortar_ChargeWindup",
		&"Mortar_Fire", &"Mortar_RefillRecover", &"TripleLob_Barrage",
		&"Hit_React", &"Stagger_LidSnap", &"Death"
	]
	var missing: Array[StringName] = []
	for clip in expected_clips:
		if not mortar.anim_controller.has_clip(clip):
			missing.append(clip)
	_assert(missing.is_empty(), "All 9 PitcherMortar_* animation clips bound (missing=%s)" % [str(missing)])
	_assert(mortar.state_machine.get_current_state_name() == &"Idle", "Starts in Idle with no player")

	# 2. Spawn player to the side -> Aim_Turn -> Mortar_ChargeWindup -> Mortar_Fire -> Mortar_RefillRecover
	var player := _make_dummy_player(arena, Vector3(9.0, 0.0, -3.0))
	var player_health := player.get_node("HealthComponent") as HealthComponent
	var player_hurtbox := player.get_node("Hurtbox3D") as Hurtbox3D
	var player_hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		player_hits.append(hd)
	)

	var launched_bombs: Array[DigestiveAcidBomb] = []
	mortar.bomb_launched.connect(func(b: DigestiveAcidBomb) -> void:
		launched_bombs.append(b)
	)

	var saw_aim := false
	var saw_charge := false
	var saw_fire := false
	var saw_refill := false
	var saw_marker := false
	for _i in range(180):
		await _step_physics(1)
		var st := mortar.state_machine.get_current_state_name()
		if st == &"Aim_Turn":
			saw_aim = true
		elif st == &"Mortar_ChargeWindup":
			saw_charge = true
			saw_marker = saw_marker or mortar.vfx._markers.size() == 1
		elif st == &"Mortar_Fire":
			saw_fire = true
		elif st == &"Mortar_RefillRecover":
			saw_refill = true
			break

	_assert(saw_aim, "Entered Aim_Turn to track off-axis player")
	_assert(saw_charge, "Entered Mortar_ChargeWindup")
	_assert(saw_fire, "Transitioned to Mortar_Fire")
	_assert(launched_bombs.size() == 1, "Launched 1 high-arcing DigestiveAcidBomb (count=%d)" % launched_bombs.size())
	_assert(saw_refill, "Entered Mortar_RefillRecover")
	_assert(saw_marker, "Landing marker shown during the charge")
	var bomb := launched_bombs[0]
	_assert(is_instance_valid(bomb) and is_instance_valid(bomb._marker) and bomb.marker_start > 0.4, "The marker stays with the bomb until it lands (from %.2f)" % bomb.marker_start)
	var marker := bomb._marker

	# Wait for acid bomb to land -> spawns DigestiveAcidPool + applies Armor Melt (1.35x) to player!
	await _step_physics(65)
	var pools: Array[DigestiveAcidPool] = []
	for child in arena.get_children():
		if child is DigestiveAcidPool:
			pools.append(child as DigestiveAcidPool)
	_assert(pools.size() >= 1, "Acid bomb spawned DigestiveAcidPool (count=%d)" % pools.size())
	_assert(player_hits.size() >= 1, "Acid bomb / pool damaged player (hits=%d)" % player_hits.size())
	_assert(is_equal_approx(player_health.damage_multiplier, 1.35), "DigestiveAcidPool applied Armor Melt (1.35x) to standing player (mult=%.2f)" % player_health.damage_multiplier)

	_assert(not is_instance_valid(marker), "The marker is gone after the impact")

	# Stepping out of pool restores damage_multiplier to 1.0
	player.global_position = Vector3(-12.0, 0.0, -3.0)
	await _step_physics(3)
	_assert(is_equal_approx(player_health.damage_multiplier, 1.0), "Armor Melt cleanly restored to 1.0 after leaving pool")

	# 3. Heavy hit during Mortar_ChargeWindup triggers Stagger_LidSnap and cancels shot!
	mortar.state_machine.transition_to(&"Mortar_ChargeWindup")
	await _step_physics(4)
	var heavy_hit := HitData.create(16.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, player, 30.0, true)
	mortar.hurtbox.receive_hit(heavy_hit)
	await _step_physics(2)
	_assert(mortar.state_machine.get_current_state_name() == &"Stagger_LidSnap", "Heavy hit interrupts ChargeWindup into Stagger_LidSnap")
	_assert(mortar.vfx._markers.is_empty(), "A cancelled shot takes its marker away")
	await _step_physics(38)

	# 4. Elite TripleLob_Barrage fires 3 bombs!
	var prev_bombs := launched_bombs.size()
	mortar.is_elite = true
	mortar.clear_all_cooldowns()
	mortar.state_machine.transition_to(&"TripleLob_Barrage")
	for _i in range(90):
		await _step_physics(1)
		if mortar.state_machine.get_current_state_name() == &"Mortar_RefillRecover":
			break
	_assert(launched_bombs.size() - prev_bombs == 3, "TripleLob_Barrage launched 3 staggered acid bombs (fired=%d)" % (launched_bombs.size() - prev_bombs))

	# 5. Lethal hit -> Death
	var lethal := HitData.create(999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, player, 50.0, true)
	mortar.hurtbox.receive_hit(lethal)
	await _step_physics(4)
	_assert(mortar.health.is_dead, "Pitcher-Mortar died on lethal hit")
	_assert(mortar.state_machine.get_current_state_name() == &"Death", "Transitioned to Death state")
	_assert(mortar.hurtbox.invulnerable, "Hurtbox disabled on Death")

	arena.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== PITCHER-MORTAR TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL PITCHER-MORTAR TESTS PASSED ===")
		quit(0)
