extends SceneTree
## Headless verification test for 12 — The Glasswing Skimmer.

const SKIMMER_SCENE := "res://scenes/enemies/glasswing_skimmer/glasswing_skimmer.tscn"
var _failures: int = 0

func _init() -> void:
	call_deferred(&"_run_tests")

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] ", msg)
	else:
		_failures += 1
		push_error("  [FAIL] " + msg)
		print("  [FAIL] ", msg)

func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame

func _run_tests() -> void:
	print("=== Running 12 — The Glasswing Skimmer Verification Suite ===")
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(50, 1, 50)
	fcol.shape = fbox
	fcol.position = Vector3(0, -0.5, 0)
	floor_body.add_child(fcol)
	arena.add_child(floor_body)

	var sk := (load(SKIMMER_SCENE) as PackedScene).instantiate() as GlasswingSkimmerEnemy
	arena.add_child(sk)
	await _step_physics(4)

	var expected := [&"Idle_Hover", &"Move_StrafeGlide", &"Aim_LockWindup", &"NeedleVolley_Fire", &"StrafeDash_Burst", &"DiveSting_Melee", &"Hit_React", &"Stagger_Flutter", &"Death"]
	var missing: Array[StringName] = []
	for c in expected:
		if not sk.anim_controller.has_clip(c):
			missing.append(c)
	_assert(missing.is_empty(), "All 9 Glasswing_* animation clips bound (missing=%s)" % [str(missing)])

	var player := Node3D.new()
	player.add_to_group(&"player")
	arena.add_child(player)
	player.global_position = Vector3(0, 0, -7.5)
	var hb := Hurtbox3D.new()
	hb.name = "Hurtbox3D"
	hb.collision_layer = 16
	var hcol := CollisionShape3D.new()
	var hbox := BoxShape3D.new()
	hbox.size = Vector3(1.2, 1.8, 1.2)
	hcol.shape = hbox
	hcol.position = Vector3(0, 0.9, 0)
	hb.add_child(hcol)
	player.add_child(hb)

	var hits: Array[HitData] = []
	hb.hit_received.connect(func(hd: HitData) -> void: hits.append(hd))
	var fired: Array[CyanNeedleProjectile] = []
	sk.needle_fired.connect(func(b: CyanNeedleProjectile) -> void: fired.append(b))

	var events: Array[StringName] = []
	sk.combat_vfx_event.connect(func(ev: StringName, _payload: Dictionary) -> void: events.append(ev))
	var saw_aim := false
	var saw_laser := false
	var saw_fire := false
	var saw_dash := false
	for _i in range(150):
		await _step_physics(1)
		var st := sk.state_machine.get_current_state_name()
		if st == &"Aim_LockWindup":
			saw_aim = true
			if sk.laser_sight.visible:
				saw_laser = true
		elif st == &"NeedleVolley_Fire":
			saw_fire = true
		elif st == &"StrafeDash_Burst":
			saw_dash = true
			break
	_assert(saw_aim and saw_laser, "Entered Aim_LockWindup with cyan LaserSight")
	_assert(saw_fire and fired.size() == 3, "Fired 3 cyan needle bolts (count=%d)" % fired.size())
	_assert(events.has(&"skimmer_strafe_dash"), "Dash burst effect fired")
	_assert(saw_dash, "Chained directly into StrafeDash_Burst")

	await _step_physics(35)
	_assert(hits.size() >= 1, "Cyan needle volley hit player (hits=%d)" % hits.size())

	# Heavy hit -> Stagger_Flutter
	sk.hurtbox.receive_hit(HitData.create(15.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, player, 25.0, true))
	await _step_physics(2)
	_assert(sk.state_machine.get_current_state_name() == &"Stagger_Flutter", "Heavy hit triggers Stagger_Flutter")
	await _step_physics(40)

	# Close player -> DiveSting_Melee
	sk.clear_all_cooldowns()
	player.global_position = sk.global_position + Vector3(0, 0, -1.8)
	await _step_physics(6)
	_assert(sk.state_machine.get_current_state_name() == &"DiveSting_Melee", "Close player triggers DiveSting_Melee")

	await _step_physics(10)
	_assert(events.has(&"skimmer_dive_start") and events.has(&"skimmer_dive_sting"), "Dive warning and sting effects fired")

	# Death
	sk.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, player, 50.0, true))
	await _step_physics(4)
	_assert(sk.health.is_dead and sk.state_machine.get_current_state_name() == &"Death", "Transitions cleanly to Death")

	# Removed while aiming, with a needle in the air: nothing breaks or stays
	await _step_physics(180)
	var before := arena.get_child_count()
	var second := (load(SKIMMER_SCENE) as PackedScene).instantiate() as GlasswingSkimmerEnemy
	arena.add_child(second)
	second.global_position = Vector3(12, 0, 12)
	second.state_machine.transition_to(&"Aim_LockWindup")
	await _step_physics(6)
	second.fire_needle_bolt()
	second.queue_free()
	await create_timer(2.6).timeout
	_assert(arena.get_child_count() == before, "Effects free themselves after the Skimmer is removed")

	arena.queue_free()
	await _step_physics(2)
	if _failures > 0:
		quit(1)
	else:
		print("=== ALL GLASSWING SKIMMER TESTS PASSED ===")
		quit(0)
