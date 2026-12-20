extends SceneTree
## Headless verification test for 09 — The Vial-Hauler (Floor 2 Ranged Lobber / Hazard Spawner).

const VIAL_HAULER_SCENE := "res://scenes/enemies/vial_hauler/vial_hauler.tscn"
const COMPACTOR_SCENE := "res://scenes/enemies/compactor/compactor.tscn"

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
	print("=== Running 09 — The Vial-Hauler Verification Suite ===")

	var arena := Node3D.new()
	arena.name = "TestArena"
	root.add_child(arena)
	_make_floor(arena)

	var packed := load(VIAL_HAULER_SCENE) as PackedScene
	_assert(packed != null, "Loaded vial_hauler.tscn")
	if packed == null:
		quit(1)
		return

	var hauler := packed.instantiate() as VialHaulerEnemy
	arena.add_child(hauler)
	hauler.global_position = Vector3(0.0, 0.0, 0.0)
	await _step_physics(4)

	# 1. Verify all 10 VialHauler_* animation clips exist
	var expected_clips := [
		&"Idle", &"Move_Strut", &"Move_Retreat",
		&"Salvo_Windup", &"Salvo_Throw3", &"Salvo_Reload",
		&"RackExplode_Stagger", &"Panic_Run", &"Hit_React", &"Death"
	]
	var missing: Array[StringName] = []
	for clip in expected_clips:
		if not hauler.anim_controller.has_clip(clip):
			missing.append(clip)
	_assert(missing.is_empty(), "All 10 VialHauler_* animation clips bound (missing=%s)" % [str(missing)])
	_assert(hauler.state_machine.get_current_state_name() == &"Idle", "Starts in Idle with no player")

	# 2. Spawn player at lobbing range (8.0m) -> Salvo_Windup -> Salvo_Throw3 (3 flasks) -> Salvo_Reload
	var player := _make_dummy_player(arena, Vector3(0.0, 0.0, -8.0))
	var player_hurtbox := player.get_node("Hurtbox3D") as Hurtbox3D
	var player_hits: Array[HitData] = []
	player_hurtbox.hit_received.connect(func(hd: HitData) -> void:
		player_hits.append(hd)
	)

	var thrown_flasks: Array[ChemicalFlaskProjectile] = []
	hauler.flask_thrown.connect(func(f: ChemicalFlaskProjectile, _idx: int) -> void:
		thrown_flasks.append(f)
	)

	var saw_windup := false
	var saw_telegraphs := false
	var saw_throw := false
	var saw_reload := false
	for _i in range(150):
		await _step_physics(1)
		var st := hauler.state_machine.get_current_state_name()
		if st == &"Salvo_Windup":
			saw_windup = true
			if hauler.salvo_targets.size() == 3:
				saw_telegraphs = true
		elif st == &"Salvo_Throw3":
			saw_throw = true
		elif st == &"Salvo_Reload":
			saw_reload = true
			break

	_assert(saw_windup, "Entered Salvo_Windup")
	_assert(saw_telegraphs, "Computed & spawned 3 staggered splash telegraphs")
	_assert(saw_throw, "Transitioned to Salvo_Throw3")
	_assert(thrown_flasks.size() == 3, "Hurled 3 ChemicalFlaskProjectiles (count=%d)" % thrown_flasks.size())
	_assert(saw_reload, "Entered Salvo_Reload recovery window")

	# Wait for flasks to land, shatter into CorrosiveMistHazard, and damage player!
	await _step_physics(55)
	var mist_count := 0
	for child in arena.get_children():
		if child is CorrosiveMistHazard:
			mist_count += 1
	_assert(mist_count >= 1, "Shattered flasks spawned CorrosiveMistHazard clouds (count=%d)" % mist_count)
	_assert(player_hits.size() >= 1, "Flask splash / corrosive mist damaged player (hits=%d)" % player_hits.size())

	# 3. Approaching close triggers Move_Retreat
	player.global_position = hauler.global_position + Vector3(0.0, 0.0, -2.5)
	await _step_physics(10)
	_assert(hauler.state_machine.get_current_state_name() == &"Move_Retreat", "Close player triggers Move_Retreat")

	# 4. Critical Back-Hit (Rack Explode) damages nearby enemy and sends Vial-Hauler into Panic_Run!
	var bystander := (load(COMPACTOR_SCENE) as PackedScene).instantiate() as EnemyBase
	arena.add_child(bystander)
	bystander.global_position = hauler.global_position + Vector3(2.2, 0.0, 0.0)
	await _step_physics(2)
	var bystander_hp_before := bystander.health.current_health

	# Strike from behind: knockback_direction matches hauler's forward vector
	var fwd := hauler.movement.get_forward()
	var back_heavy := HitData.create(12.0, HitData.HitStrength.HEAVY, 6.0, fwd, player, 30.0, true)
	hauler.hurtbox.receive_hit(back_heavy)
	await _step_physics(2)
	_assert(hauler.is_rack_broken, "Heavy back-hit sets is_rack_broken = true")
	_assert(hauler.state_machine.get_current_state_name() == &"RackExplode_Stagger", "Heavy back-hit triggers RackExplode_Stagger")
	_assert(bystander.health.current_health < bystander_hp_before, "Rack explosion chain-reaction damaged nearby enemy (%.1f -> %.1f)" % [bystander_hp_before, bystander.health.current_health])

	# Wait for RackExplode_Stagger to finish -> transitions into Panic_Run
	await _step_physics(50)
	_assert(hauler.state_machine.get_current_state_name() == &"Panic_Run", "Transitions RackExplode_Stagger -> Panic_Run")

	# 5. Lethal hit -> Death
	var lethal := HitData.create(999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, player, 50.0, true)
	hauler.hurtbox.receive_hit(lethal)
	await _step_physics(4)
	_assert(hauler.health.is_dead, "Vial-Hauler died on lethal hit")
	_assert(hauler.state_machine.get_current_state_name() == &"Death", "Transitioned to Death state")
	_assert(hauler.hurtbox.invulnerable, "Hurtbox disabled on Death")

	arena.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== VIAL-HAULER TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL VIAL-HAULER TESTS PASSED ===")
		quit(0)
