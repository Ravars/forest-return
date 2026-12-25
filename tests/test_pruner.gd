extends SceneTree
## Headless verification test for 06 — The Pruner (Floor 2 Assassin / Dasher).

const PRUNER_SCENE := "res://scenes/enemies/pruner/pruner.tscn"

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
	box.size = Vector3(40.0, 1.0, 40.0)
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

	var hurtbox := Hurtbox3D.new()
	hurtbox.name = "PlayerHurtbox"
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
	print("=== Running 06 — The Pruner Verification Suite ===")

	var arena := Node3D.new()
	arena.name = "TestArena"
	root.add_child(arena)
	_make_floor(arena)

	var packed := load(PRUNER_SCENE) as PackedScene
	_assert(packed != null, "Loaded pruner.tscn")
	if packed == null:
		quit(1)
		return

	var pruner := packed.instantiate() as PrunerEnemy
	arena.add_child(pruner)
	pruner.global_position = Vector3(0.0, 0.0, 0.0)
	await _step_physics(4)

	# 1. Verify all 10 Pruner animation clips exist
	var expected_clips := [
		&"Idle", &"Move_Stalk", &"Move_Backstep",
		&"DashSlash_DoubleSnap", &"DashSlash_DashLoop",
		&"DashSlash_XCross", &"DashSlash_BladeLock",
		&"QuickSnip_Melee", &"Hit_React", &"Death"
	]
	var missing: Array[StringName] = []
	for clip in expected_clips:
		if not pruner.anim_controller.has_clip(clip):
			missing.append(clip)
	_assert(missing.is_empty(), "All 10 Pruner_* animation clips bound (missing=%s)" % [str(missing)])
	_assert(pruner.state_machine.get_current_state_name() == &"Idle", "Starts in Idle with no player")

	# 2. Spawn player at Dash-Slash range (6.0m) -> triggers Move_Stalk -> DashSlash_DoubleSnap
	var player := _make_dummy_player(arena, Vector3(0.0, 0.0, -6.0))
	var player_hurtbox := player.get_node("PlayerHurtbox") as Hurtbox3D
	var hits_received: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		hits_received.append(hd)
	)

	var vfx_events: Array[StringName] = []
	pruner.combat_vfx_event.connect(func(ev: StringName, _payload: Dictionary) -> void:
		vfx_events.append(ev)
	)

	# Step until DoubleSnap begins
	var saw_double_snap := false
	var saw_lane_decal := false
	var saw_dash_loop := false
	var saw_xcross := false
	var saw_blade_lock := false
	for _i in range(180):
		await _step_physics(1)
		var st := pruner.state_machine.get_current_state_name()
		if st == &"DashSlash_DoubleSnap":
			saw_double_snap = true
			if pruner.dash_lane_decal.visible:
				saw_lane_decal = true
		elif st == &"DashSlash_DashLoop":
			saw_dash_loop = true
		elif st == &"DashSlash_XCross":
			saw_xcross = true
		elif st == &"DashSlash_BladeLock":
			saw_blade_lock = true
			break

	_assert(saw_double_snap, "Entered DashSlash_DoubleSnap telegraph")
	_assert(saw_lane_decal, "Displayed crimson DashLaneDecal during DoubleSnap")
	_assert(vfx_events.count(&"pruner_snap_glint") >= 2, "Fired Double-Snap glint cues (count=%d)" % vfx_events.count(&"pruner_snap_glint"))
	_assert(pruner.dash_lane_decal.material_override is ShaderMaterial, "Dash lane uses the filling danger lane")
	_assert(vfx_events.count(&"pruner_xcross_slash") == 1, "X-cross effect fired once with the slash")
	_assert(saw_dash_loop, "Transitioned to DashSlash_DashLoop")
	_assert(saw_xcross, "Transitioned to DashSlash_XCross")
	_assert(hits_received.size() >= 1, "XSlashHitbox3D landed hit on player (hits=%d)" % hits_received.size())
	_assert(saw_blade_lock, "Entered DashSlash_BladeLock punish recovery")
	_assert(not pruner.dash_lane_decal.visible, "DashLaneDecal hidden after telegraph")

	# 3. Light hit during BladeLock interrupts into Hit_React
	var light_hit := HitData.create(10.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player, 8.0, false)
	pruner.hurtbox.receive_hit(light_hit)
	await _step_physics(2)
	_assert(pruner.state_machine.get_current_state_name() == &"Hit_React", "Light hit during BladeLock interrupts into Hit_React")

	# Wait for Hit_React to finish
	await _step_physics(22)

	# 4. Close-range QuickSnip_Melee + Backstep follow-up
	pruner.clear_state_delay()
	player.global_position = pruner.global_position + Vector3(0.0, 0.0, -1.5)
	var saw_quick_snip := false
	var saw_backstep := false
	var prev_hits := hits_received.size()
	for _i in range(90):
		await _step_physics(1)
		var st := pruner.state_machine.get_current_state_name()
		if st == &"QuickSnip_Melee":
			saw_quick_snip = true
		elif st == &"Move_Backstep":
			saw_backstep = true
			break
	_assert(saw_quick_snip, "Triggered QuickSnip_Melee when player hugs Pruner")
	_assert(hits_received.size() > prev_hits, "QuickSnipHitbox3D damaged close player")
	_assert(vfx_events.count(&"pruner_snip_cut") == 1, "Snip arc fired with the snip hitbox")
	_assert(saw_backstep, "Followed QuickSnip_Melee with Move_Backstep to reset dash spacing")

	# 5. Heavy hit interrupts DashSlash_DoubleSnap
	pruner.state_machine.transition_to(&"DashSlash_DoubleSnap")
	await _step_physics(4)
	var heavy_hit := HitData.create(15.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player, 35.0, true)
	pruner.hurtbox.receive_hit(heavy_hit)
	await _step_physics(2)
	_assert(pruner.state_machine.get_current_state_name() == &"Hit_React", "Heavy hit interrupts DashSlash_DoubleSnap")

	# 6. Lethal hit -> Death
	var lethal_hit := HitData.create(200.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, player, 50.0, true)
	pruner.hurtbox.receive_hit(lethal_hit)
	await _step_physics(4)
	_assert(pruner.health.is_dead, "Pruner died on lethal hit")
	_assert(pruner.state_machine.get_current_state_name() == &"Death", "Transitioned to Death state")
	_assert(pruner.hurtbox.invulnerable, "Hurtbox disabled on Death")

	# 7. Removed in the middle of a dash: nothing it left behind breaks or stays
	await _step_physics(180)
	var before := arena.get_child_count()
	var second := packed.instantiate() as PrunerEnemy
	arena.add_child(second)
	second.state_machine.transition_to(&"DashSlash_DashLoop")
	await _step_physics(6)
	second.queue_free()
	await create_timer(1.2).timeout
	_assert(arena.get_child_count() == before, "Effects free themselves after the Pruner is removed mid-dash")

	arena.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== PRUNER TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL PRUNER TESTS PASSED ===")
		quit(0)
