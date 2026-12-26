extends SceneTree
## Headless regression tests for the Phase 1 architectural improvements:
## - Co-op BoxShape3D_maul isolation
## - PerformanceDirector priority-based Engine.time_scale coordinator
## - CombatDelivery generic &"attack_barriers" protocol
## - EnemyBase.is_boss() / RootBindEffect capability check
## - ProjectileReflector &"reflectable_projectiles" + reflect_from_slam() contract
## - SharedFx / CentipedeFx / BeamFx compatibility
## - PackPacing & RunPowers.start_new_run() reset
## - BossArenaController polymorphic interface across all 4 boss arenas

const TANK_SCENE := preload("res://scenes/player/tank/player_tank.tscn")
const ROSE_SCENE := preload("res://scenes/player/rose/player_rose.tscn")

var _failed: bool = false
var _root_arena: Node3D = null


class MockBarrier extends Node3D:
	var intercepted_count: int = 0

	func _ready() -> void:
		add_to_group(CombatDelivery.BARRIER_GROUP)

	func intercepts_hit(_attacker: Node3D, _hurtbox: Hurtbox3D, _hit_data: HitData) -> bool:
		intercepted_count += 1
		return true


class MockProjectile extends Node3D:
	var reflected: bool = false

	func _ready() -> void:
		add_to_group(ProjectileReflector.REFLECTABLE_GROUP)

	func reflect_from_slam(_player: Node3D, _origin: Vector3) -> bool:
		reflected = true
		return true


func _assert(cond: bool, msg: String) -> void:
	print(("PASS: %s" if cond else "FAIL: %s") % msg)
	if not cond:
		push_error("ASSERT FAILED: %s" % msg)
		_failed = true


func _step(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _initialize() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	_root_arena = Node3D.new()
	root.add_child(_root_arena)

	await _test_coop_maul_shape_isolation()
	_test_time_scale_coordinator()
	await _test_generic_barrier_protocol()
	await _test_reflectable_projectile_contract()
	_test_shared_fx_and_beam_fx()
	_test_pack_pacing_reset()
	_test_boss_arena_polymorphism()
	_test_phase2_contracts()

	_root_arena.queue_free()
	await _step(2)
	quit(1 if _failed else 0)


func _test_coop_maul_shape_isolation() -> void:
	var p1 := TANK_SCENE.instantiate() as PlayerTank
	var p2 := TANK_SCENE.instantiate() as PlayerTank
	p1.player_index = 0
	p2.player_index = 1
	_root_arena.add_child(p1)
	_root_arena.add_child(p2)
	await _step(2)

	var shape1 := (p1.maul_hitbox.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var shape2 := (p2.maul_hitbox.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var orig_p2_size := shape2.size

	var custom_atk := PlayerAttackData.new()
	custom_atk.hitbox_size = Vector3(7.5, 2.0, 4.5)
	p1.fit_hitbox(custom_atk)

	_assert(shape1 != shape2, "Co-op Tank P1 and P2 have distinct BoxShape3D instances")
	_assert(shape1.size.is_equal_approx(Vector3(7.5, 2.0, 4.5)), "P1 fit_hitbox updated P1 shape size")
	_assert(shape2.size.is_equal_approx(orig_p2_size), "P1 fit_hitbox did not mutate P2 shape size")

	var r1 := ROSE_SCENE.instantiate() as PlayerRose
	var r2 := ROSE_SCENE.instantiate() as PlayerRose
	_root_arena.add_child(r1)
	_root_arena.add_child(r2)
	await _step(2)
	var rshape1 := (r1.maul_hitbox.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var rshape2 := (r2.maul_hitbox.get_child(0) as CollisionShape3D).shape as BoxShape3D
	_assert(rshape1 != rshape2, "Co-op Rose P1 and P2 have distinct BoxShape3D instances")

	p1.queue_free()
	p2.queue_free()
	r1.queue_free()
	r2.queue_free()
	await _step(2)


func _test_time_scale_coordinator() -> void:
	TimeScaleCoordinator.clear_all()
	_assert(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale starts at 1.0")

	TimeScaleCoordinator.request(&"p1_hitstop", 0.03, 20)
	_assert(is_equal_approx(Engine.time_scale, 0.03), "P1 hitstop sets time_scale to 0.03")

	TimeScaleCoordinator.request(&"p2_hitstop", 0.03, 20)
	TimeScaleCoordinator.request(&"warmup", 0.0, 100)
	_assert(is_equal_approx(Engine.time_scale, 0.0), "Higher priority warmup overrides hitstop to 0.0")

	TimeScaleCoordinator.release(&"warmup")
	_assert(is_equal_approx(Engine.time_scale, 0.03), "Releasing warmup restores active hitstop 0.03")

	TimeScaleCoordinator.release(&"p1_hitstop")
	_assert(is_equal_approx(Engine.time_scale, 0.03), "Releasing P1 hitstop keeps P2 hitstop active")

	TimeScaleCoordinator.release(&"p2_hitstop")
	_assert(is_equal_approx(Engine.time_scale, 1.0), "Releasing all locks restores Engine.time_scale to 1.0")


func _test_generic_barrier_protocol() -> void:
	var attacker := Node3D.new()
	attacker.add_to_group(&"player")
	_root_arena.add_child(attacker)

	var hurtbox := Hurtbox3D.new()
	hurtbox.owner_entity = Node3D.new()
	_root_arena.add_child(hurtbox)

	var barrier := MockBarrier.new()
	_root_arena.add_child(barrier)
	await _step(1)

	var hit := HitData.create(10.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, attacker)
	var stopped := CombatDelivery.is_stopped_by_barrier(self, attacker, hurtbox, hit)
	_assert(stopped and barrier.intercepted_count == 1, "CombatDelivery queries generic &'attack_barriers' protocol without AegisBarrier import")

	barrier.queue_free()
	attacker.queue_free()
	hurtbox.owner_entity.queue_free()
	hurtbox.queue_free()
	await _step(1)


func _test_reflectable_projectile_contract() -> void:
	var player := Node3D.new()
	_root_arena.add_child(player)
	var proj := MockProjectile.new()
	_root_arena.add_child(proj)
	proj.global_position = Vector3(1.0, 0.5, 0.0)
	await _step(1)

	var reflected := ProjectileReflector.reflect_around(player, Vector3.ZERO, 3.0)
	_assert(reflected.size() == 1 and proj.reflected, "ProjectileReflector discovers &'reflectable_projectiles' and calls reflect_from_slam()")

	proj.queue_free()
	player.queue_free()
	await _step(1)


func _test_shared_fx_and_beam_fx() -> void:
	_assert(CentipedeFx.PUFF == SharedFx.PUFF, "CentipedeFx inherits SharedFx texture constants")
	_assert(ThornRailSight.BEAM_SHADER == BeamFx.BEAM_SHADER, "ThornRailSight shares BeamFx.BEAM_SHADER")
	var strip := BeamFx.strip_mesh(true)
	_assert(strip != null and strip.get_surface_count() == 1, "BeamFx.strip_mesh(true) builds valid ArrayMesh")


func _test_pack_pacing_reset() -> void:
	PackPacing.reset()
	_assert(PackPacing.is_ready(&"test_key", 1.0), "PackPacing key is ready after reset")
	PackPacing.mark(&"test_key")
	_assert(not PackPacing.is_ready(&"test_key", 1.0), "PackPacing key is on cooldown immediately after mark()")
	RunPowers.start_new_run()
	_assert(PackPacing.is_ready(&"test_key", 1.0), "RunPowers.start_new_run() resets PackPacing")


func _test_boss_arena_polymorphism() -> void:
	var arenas: Array[BossArenaController] = [
		HarvesterBossArenaController.new(),
		ConduitCentipedeArenaController.new(),
		SovereignGlasshouseArenaController.new(),
		OasisEngineArenaController.new(),
	]
	for arena in arenas:
		_assert(arena is BossArenaController, "%s extends BossArenaController" % arena.get_script().get_global_name())
		_assert(not arena.get_floor_room_code().is_empty() and not arena.get_boss_title().is_empty(), "%s exposes floor code and title" % arena.get_script().get_global_name())
		arena.free()


func _test_phase2_contracts() -> void:
	_assert(PlayerForms.portrait_id(PlayerForms.STALKER) == "stalker", "PlayerForms.portrait_id resolves form portraits centrally")
	_assert(StoryCast.has(&"oasis_engine"), "StoryCast includes Floor 4 boss oasis_engine")
	_assert(UITokens.get_floor_accent(UITokens.FloorTheme.FLOOR_4_FALSE_DESERT) != UITokens.ACCENT_BRASS, "UITokens.FloorTheme supports FLOOR_4_FALSE_DESERT")
	var lbl := WorldSign3D.make_label("TEST", Color.WHITE)
	_assert(lbl is Label3D and lbl.text == "TEST", "WorldSign3D.make_label creates shared 3D billboard label")
	lbl.free()
	_assert(not SafeConfig.is_persistent("user://garden.cfg", "user://garden.cfg"), "SafeConfig isolates default paths in headless script tests")
	_assert(SafeConfig.is_persistent("user://custom_test.cfg", "user://garden.cfg"), "SafeConfig allows custom test paths")
	_assert(BreakableProp.SPILL_DATA != null, "BreakableProp preloads SPILL_DATA instead of runtime load()")
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 44100
	wav.data = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	AudioUtil.ensure_wav_loop(wav)
	_assert(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end > 0, "AudioUtil.ensure_wav_loop configures LOOP_FORWARD with non-zero loop_end")
