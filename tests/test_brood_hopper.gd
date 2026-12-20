extends SceneTree
## Headless verification test for 11 — The Brood-Hopper + TadpoleMineDrone minions.

const BROOD_HOPPER_SCENE := "res://scenes/enemies/brood_hopper/brood_hopper.tscn"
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
	print("=== Running 11 — The Brood-Hopper Verification Suite ===")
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

	var hopper := (load(BROOD_HOPPER_SCENE) as PackedScene).instantiate() as BroodHopperEnemy
	arena.add_child(hopper)
	await _step_physics(4)

	var expected := [&"Idle", &"Move_SmallHop", &"Leap_CrouchWindup", &"Leap_AirLoop", &"Leap_LandAndShake", &"Brood_SpawnBurst", &"TongueSnap_Melee", &"Hit_React", &"Stagger_Flip", &"Death"]
	var missing: Array[StringName] = []
	for c in expected:
		if not hopper.anim_controller.has_clip(c):
			missing.append(c)
	_assert(missing.is_empty(), "All 10 BroodHopper_* animation clips bound (missing=%s)" % [str(missing)])

	var player := Node3D.new()
	player.add_to_group(&"player")
	arena.add_child(player)
	player.global_position = Vector3(0, 0, -6.5)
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

	var saw_windup := false
	var saw_air := false
	var saw_land := false
	for _i in range(150):
		await _step_physics(1)
		var st := hopper.state_machine.get_current_state_name()
		if st == &"Leap_CrouchWindup":
			saw_windup = true
		elif st == &"Leap_AirLoop":
			saw_air = true
		elif st == &"Leap_LandAndShake":
			saw_land = true
			if hopper.get_active_drone_count() >= 2:
				break
	_assert(saw_windup and saw_air and saw_land, "Completed Leap_CrouchWindup -> Leap_AirLoop -> Leap_LandAndShake")
	_assert(hopper.get_active_drone_count() == 3, "Shook off 3 TadpoleMineDrones on landing (count=%d)" % hopper.get_active_drone_count())

	# Heavy hit triggers Stagger_Flip
	hopper.hurtbox.receive_hit(HitData.create(15.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, player, 30.0, true))
	await _step_physics(2)
	_assert(hopper.state_machine.get_current_state_name() == &"Stagger_Flip", "Heavy hit triggers Stagger_Flip")
	await _step_physics(40)

	# Close player triggers TongueSnap_Melee
	hopper.clear_all_cooldowns()
	player.global_position = hopper.global_position + Vector3(0, 0, -1.6)
	await _step_physics(6)
	_assert(hopper.state_machine.get_current_state_name() == &"TongueSnap_Melee", "Close player triggers TongueSnap_Melee")

	# Lethal hit -> Death
	hopper.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, player, 50.0, true))
	await _step_physics(4)
	_assert(hopper.health.is_dead and hopper.state_machine.get_current_state_name() == &"Death", "Transitions cleanly to Death")

	arena.queue_free()
	await _step_physics(2)
	if _failures > 0:
		quit(1)
	else:
		print("=== ALL BROOD-HOPPER TESTS PASSED ===")
		quit(0)
