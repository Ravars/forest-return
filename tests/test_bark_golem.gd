extends SceneTree
## Headless verification test for 08 — The Bark-Golem (Floor 2 Heavy / Tank).

const BARK_GOLEM_SCENE := "res://scenes/enemies/bark_golem/bark_golem.tscn"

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
	box.size = Vector3(50.0, 1.0, 50.0)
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
	print("=== Running 08 — The Bark-Golem Verification Suite ===")

	var arena := Node3D.new()
	arena.name = "TestArena"
	root.add_child(arena)
	_make_floor(arena)

	var packed := load(BARK_GOLEM_SCENE) as PackedScene
	_assert(packed != null, "Loaded bark_golem.tscn")
	if packed == null:
		quit(1)
		return

	var golem := packed.instantiate() as BarkGolemEnemy
	arena.add_child(golem)
	golem.global_position = Vector3(0.0, 0.0, 0.0)
	await _step_physics(4)

	# 1. Verify all 11 BarkGolem_* animation clips exist
	var expected_clips := [
		&"Idle", &"Move_Stomp", &"Block_Hit",
		&"ShieldBreak_Stagger", &"Stagger_ExposedLoop",
		&"Slam_Windup", &"Slam_Impact", &"Slam_Recovery",
		&"ShieldBash_Swipe", &"Hit_React", &"Death_Liberation"
	]
	var missing: Array[StringName] = []
	for clip in expected_clips:
		if not golem.anim_controller.has_clip(clip):
			missing.append(clip)
	_assert(missing.is_empty(), "All 11 BarkGolem_* animation clips bound (missing=%s)" % [str(missing)])
	_assert(golem.state_machine.get_current_state_name() == &"Idle", "Starts in Idle with no player")
	_assert(golem.is_frontal_block_active(), "Frontal wooden slab-shield block active in Idle")

	# 2. Frontal Light hit is blocked -> triggers Block_Hit with 0 damage!
	var player := _make_dummy_player(arena, Vector3(0.0, 0.0, -7.0))
	var player_hurtbox := player.get_node("Hurtbox3D") as Hurtbox3D
	var player_hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		player_hits.append(hd)
	)
	var hp_initial := golem.health.current_health
	# Incoming frontal strike pushes golem backward (+Z), so knockback_direction = Vector3.BACK
	var frontal_light := HitData.create(12.0, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, player, 8.0, false)
	var accepted := golem.hurtbox.receive_hit(frontal_light)
	await _step_physics(2)
	_assert(not accepted, "Frontal light hit deflected by wooden slab-shield")
	_assert(is_equal_approx(golem.health.current_health, hp_initial), "Zero HP lost on frontal block")
	_assert(golem.state_machine.get_current_state_name() == &"Block_Hit", "Frontal block transitions to Block_Hit")

	# Wait for Block_Hit to end -> returns to Move_Stomp
	await _step_physics(18)

	# 3. Backstab/Flank Light hit bypasses shield -> deals damage & triggers Hit_React!
	var back_light := HitData.create(12.0, HitData.HitStrength.LIGHT, 4.0, Vector3.FORWARD, player, 8.0, false)
	var back_accepted := golem.hurtbox.receive_hit(back_light)
	await _step_physics(2)
	_assert(back_accepted, "Back/flank light hit bypasses frontal shield")
	_assert(golem.health.current_health < hp_initial, "Flank hit deals real HP damage")
	_assert(golem.state_machine.get_current_state_name() == &"Hit_React", "Flank hit triggers Hit_React")
	await _step_physics(18)

	# 4. Strong Heavy hit shatters guard -> ShieldBreak_Stagger -> Stagger_ExposedLoop (1.45x vulnerability)!
	var heavy_hit := HitData.create(20.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, player, 40.0, true)
	golem.hurtbox.receive_hit(heavy_hit)
	await _step_physics(2)
	_assert(golem.state_machine.get_current_state_name() == &"ShieldBreak_Stagger", "Strong Heavy hit shatters guard into ShieldBreak_Stagger")
	_assert(not golem.is_frontal_block_active(), "Frontal block disabled during ShieldBreak_Stagger")
	_assert(not golem.vfx.is_shield_whole() and golem.vfx._stump.visible, "Broken shield stump replaces the slab")

	var saw_exposed := false
	for _i in range(70):
		await _step_physics(1)
		if golem.state_machine.get_current_state_name() == &"Stagger_ExposedLoop":
			saw_exposed = true
			break
	_assert(saw_exposed, "Transitions ShieldBreak_Stagger -> Stagger_ExposedLoop")
	_assert(is_equal_approx(golem.health.damage_multiplier, 1.45), "Exposed punish window grants 1.45x damage multiplier")

	# Wait for exposed window to finish
	await _step_physics(100)
	_assert(is_equal_approx(golem.health.damage_multiplier, 1.0), "Damage multiplier resets to 1.0 after Stagger_ExposedLoop")
	_assert(golem.vfx.is_shield_whole() and not golem.vfx._stump.visible, "Slab grows back with the guard")

	# 5. Overhead Slam -> Slam_Windup (wedge decal) -> Slam_Impact (fires 7 WoodSplinterProjectiles!) -> Slam_Recovery
	var splinter_counts: Array[int] = []
	golem.splinters_fired.connect(func(c: int) -> void:
		splinter_counts.append(c)
	)
	golem.clear_all_cooldowns()
	player.global_position = golem.global_position + Vector3(0.0, 0.0, -4.4)
	var saw_windup := false
	var saw_wedge := false
	var saw_impact := false
	var saw_recovery := false
	for _i in range(130):
		await _step_physics(1)
		var st := golem.state_machine.get_current_state_name()
		if st == &"Slam_Windup":
			saw_windup = true
			if golem.slam_wedge_decal.visible:
				saw_wedge = true
		elif st == &"Slam_Impact":
			saw_impact = true
		elif st == &"Slam_Recovery":
			saw_recovery = true
			break
	_assert(saw_windup, "Entered Slam_Windup")
	_assert(saw_wedge, "Displayed crimson SlamWedgeDecal during Slam_Windup")
	_assert(saw_impact, "Transitioned to Slam_Impact")
	_assert(splinter_counts.size() == 1 and splinter_counts[0] == 7, "Slam_Impact fired fan of 7 WoodSplinterProjectiles (counts=%s)" % [str(splinter_counts)])
	_assert(saw_recovery, "Entered Slam_Recovery")
	_assert(arena.has_node("BarkGolemCrater"), "Slam leaves a crater")
	_assert(not golem.slam_wedge_decal.visible, "Wedge decal is gone after the slam")

	# Let splinters fly into player at -4.4m
	await _step_physics(30)
	_assert(player_hits.size() >= 1, "WoodSplinterProjectile hit player (hits=%d)" % player_hits.size())

	# 6. Close-range anti-flank ShieldBash_Swipe
	golem.clear_all_cooldowns()
	player.global_position = golem.global_position + Vector3(0.0, 0.0, -1.8)
	golem.state_machine.transition_to(&"Move_Stomp")
	await _step_physics(4)
	_assert(golem.state_machine.get_current_state_name() == &"ShieldBash_Swipe", "Close player triggers anti-flank ShieldBash_Swipe")

	# 7. Lethal hit -> Death (Death_Liberation)
	var lethal := HitData.create(999.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, player, 50.0, true)
	golem.hurtbox.receive_hit(lethal)
	await _step_physics(4)
	_assert(golem.health.is_dead, "Bark-Golem died on lethal hit")
	_assert(golem.state_machine.get_current_state_name() == &"Death", "Transitioned to Death (Death_Liberation) state")
	_assert(golem.hurtbox.invulnerable, "Hurtbox disabled on Death")

	# 8. The armour bursts, the tree blossoms, and the effects clean up after themselves.
	await _step_physics(40)
	_assert(golem.vfx._bloom.visible, "Freed tree blossoms on Death")
	golem.queue_free()
	await _step_physics(300)
	var leftovers := arena.get_children().filter(func(node: Node) -> bool: return node is GeometryInstance3D or node is BarkGolemCrater)
	_assert(leftovers.is_empty(), "Effects free themselves after the golem is gone (left=%d)" % leftovers.size())

	arena.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== BARK-GOLEM TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL BARK-GOLEM TESTS PASSED ===")
		quit(0)
