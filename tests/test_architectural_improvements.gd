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
const SPROUT_SCENE := preload("res://scenes/player/sprout/player_sprout.tscn")
const STALKER_SCENE := preload("res://scenes/player/stalker/player_stalker.tscn")
const BASE_LEVEL_PATH := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_PATH := "res://scenes/rooms/floor1_run.tscn"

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
	await _test_player_base_hierarchy()
	await _test_player_spawn_marker_direct_spawning()
	await _test_floor_room_base_hierarchy()
	_test_legacy_arenas_removed()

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


func _test_player_base_hierarchy() -> void:
	var tank := TANK_SCENE.instantiate()
	var sprout := SPROUT_SCENE.instantiate()
	var rose := ROSE_SCENE.instantiate()
	var stalker := STALKER_SCENE.instantiate()
	for body: Node in [tank, sprout, rose, stalker]:
		_root_arena.add_child(body)
	await _step(2)

	_assert(tank is PlayerBase and tank is PlayerTank, "PlayerTank inherits PlayerBase")
	_assert(sprout is PlayerBase and not (sprout is PlayerTank), "PlayerSprout inherits PlayerBase and does not inherit PlayerTank")
	_assert(rose is PlayerBase and not (rose is PlayerTank), "PlayerRose inherits PlayerBase and does not inherit PlayerTank")
	_assert(stalker is PlayerBase and not (stalker is PlayerTank), "PlayerStalker inherits PlayerBase and does not inherit PlayerTank")
	_assert((sprout as PlayerSprout)._shockwave_hitbox == null, "PlayerSprout does not allocate ShockwaveHitbox3D (_shockwave_hitbox == null)")
	_assert((tank as PlayerTank)._shockwave_hitbox != null and (rose as PlayerRose)._shockwave_hitbox != null and (stalker as PlayerStalker)._shockwave_hitbox != null, "Tank, Rose, and Stalker allocate ShockwaveHitbox3D")

	for body: Node in [tank, sprout, rose, stalker]:
		body.queue_free()
	await _step(2)


func _test_player_spawn_marker_direct_spawning() -> void:
	var prev_locks := PlayerForms.story_locks
	var prev_arriving := IntroState.arriving
	var prev_p0 := PlayerForms.get_selected(0)
	var prev_p1 := PlayerForms.get_selected(1)
	var csm := root.get_node_or_null("CoopSessionManager")
	if csm != null and csm.has_method(&"reset_to_solo"):
		csm.call(&"reset_to_solo")
	PlayerForms.story_locks = false
	IntroState.arriving = IntroState.Arrival.NONE

	var cases := [
		[FLOOR1_RUN_PATH, PlayerForms.ROSE, PlayerRose],
		[FLOOR1_RUN_PATH, PlayerForms.STALKER, PlayerStalker],
		[BASE_LEVEL_PATH, PlayerForms.ROSE, PlayerRose],
		[BASE_LEVEL_PATH, PlayerForms.STALKER, PlayerStalker],
	]
	for entry: Array in cases:
		var scene_path: String = entry[0]
		var form_id: StringName = entry[1]
		var expected_class: Variant = entry[2]
		PlayerForms.select(0, form_id)
		var scene := (load(scene_path) as PackedScene).instantiate()
		root.add_child(scene)
		await process_frame
		await physics_frame

		var marker := scene.get_node_or_null(^"PlayerSpawn") as PlayerSpawnMarker
		var legacy_tank_node := scene.get_node_or_null(^"PlayerTank")
		var ui := scene.get_node_or_null(^"GameUI") as GameUIController
		var cam := scene.get_node_or_null(^"IsometricCamera") as IsometricFollowCamera
		var p1 := marker.spawned_player if marker != null else null
		_assert(marker != null and legacy_tank_node == null, "%s (%s) uses PlayerSpawnMarker with no PlayerTank placeholder" % [scene_path.get_file(), form_id])
		_assert(p1 != null and is_instance_of(p1, expected_class) and not (p1 is PlayerTank), "%s spawns %s directly on frame 1" % [scene_path.get_file(), form_id])
		_assert(ui != null and ui._player == p1 and ui.hud._bound_player == p1, "%s binds spawned %s to GameUIController.hud" % [scene_path.get_file(), form_id])
		_assert(cam != null and cam._target == p1, "%s binds spawned %s to IsometricFollowCamera" % [scene_path.get_file(), form_id])

		scene.queue_free()
		await _step(2)

	# 2P co-op with mixed non-Tank forms
	if csm != null and csm.has_method(&"assign_slot"):
		csm.call(&"assign_slot", 1, csm.DeviceType.JOYPAD, 0, "Sim Joypad 0")
		PlayerForms.select(0, PlayerForms.ROSE)
		PlayerForms.select(1, PlayerForms.STALKER)
		var coop_run := (load(FLOOR1_RUN_PATH) as PackedScene).instantiate()
		root.add_child(coop_run)
		await process_frame
		await physics_frame
		var players := CoopPlayerSpawner.get_all_players(coop_run)
		var coop_ui := coop_run.get_node_or_null(^"GameUI") as GameUIController
		var coop_cam := coop_run.get_node_or_null(^"IsometricCamera") as IsometricFollowCamera
		_assert(players.size() == 2 and players[0] is PlayerRose and players[1] is PlayerStalker, "2P co-op spawns mixed Rose (P1) and Stalker (P2) via PlayerSpawnMarker + CoopPlayerSpawner")
		_assert(coop_ui != null and coop_ui._player == players[0] and coop_ui._player2 == players[1] and coop_ui.hud._bound_player == players[0] and coop_ui.hud._bound_player2 == players[1], "2P co-op binds both players to GameUIController.hud")
		_assert(coop_cam != null and coop_cam._target == players[0], "2P co-op binds P1 to IsometricFollowCamera")
		coop_run.queue_free()
		await _step(2)
		csm.call(&"reset_to_solo")

	# IntroArrival LESSON & RESCUED spawn PlayerSprout directly via PlayerSpawnMarker override and grow into PlayerStalker
	for arrival_kind: IntroState.Arrival in [IntroState.Arrival.LESSON, IntroState.Arrival.RESCUED]:
		PlayerForms.select(0, PlayerForms.ROSE)
		IntroState.arriving = arrival_kind
		var hub := (load(BASE_LEVEL_PATH) as PackedScene).instantiate()
		root.add_child(hub)
		await process_frame
		await physics_frame
		var spawn := hub.get_node_or_null(^"PlayerSpawn") as PlayerSpawnMarker
		var arrival := hub.get_node_or_null(^"IntroArrival") as IntroArrival
		var hub_ui := hub.get_node_or_null(^"GameUI") as GameUIController
		_assert(spawn != null and spawn.override_form_id == PlayerForms.SPROUT, "IntroArrival (%d) sets PlayerSpawnMarker.override_form_id to SPROUT" % arrival_kind)
		_assert(spawn != null and spawn.spawned_player is PlayerSprout and not (spawn.spawned_player is PlayerTank), "IntroArrival (%d) spawns PlayerSprout directly without Tank placeholder" % arrival_kind)
		_assert(arrival != null and arrival._sprout == spawn.spawned_player and hub_ui != null and hub_ui._player == arrival._sprout, "IntroArrival (%d) binds PlayerSprout cleanly to IntroArrival and GameUI" % arrival_kind)
		if arrival_kind == IntroState.Arrival.RESCUED and arrival != null and arrival._sprout != null:
			var grown := PlayerForms.swap(arrival._sprout, PlayerForms.STALKER)
			_assert(grown is PlayerStalker and not (grown is PlayerTank), "IntroArrival RESCUED grows PlayerSprout into PlayerStalker via PlayerForms.swap()")
			_assert(spawn.spawned_player == grown and hub_ui._player == grown and hub_ui.hud._bound_player == grown, "PlayerForms.swap() updates PlayerSpawnMarker and GameUI bindings")
		hub.queue_free()
		await _step(2)

	PlayerForms.story_locks = prev_locks
	IntroState.arriving = prev_arriving
	PlayerForms.select(0, prev_p0 if prev_p0 != &"" else PlayerForms.TANK)
	PlayerForms.select(1, prev_p1 if prev_p1 != &"" else PlayerForms.TANK)
	if csm != null and csm.has_method(&"reset_to_solo"):
		csm.call(&"reset_to_solo")


func _test_floor_room_base_hierarchy() -> void:
	var room_paths := [
		"res://scenes/rooms/floor1/room_01_square.tscn",
		"res://scenes/rooms/floor2/room_01_lab_square.tscn",
		"res://scenes/rooms/floor3/room_01_orangery_court.tscn",
		"res://scenes/rooms/floor4/room_01_saguaro_court.tscn",
	]
	var rooms: Array[Node] = []
	for path: String in room_paths:
		var r := (load(path) as PackedScene).instantiate()
		_root_arena.add_child(r)
		rooms.append(r)
	await _step(2)

	var f1 := rooms[0]
	var f2 := rooms[1]
	var f3 := rooms[2]
	var f4 := rooms[3]
	_assert(f1 is Floor1Room and f1 is FloorRoomBase, "Floor1Room inherits FloorRoomBase")
	_assert(f2 is Floor2Room and f2 is FloorRoomBase and not (f2 is Floor1Room), "Floor2Room inherits FloorRoomBase and not Floor1Room")
	_assert(f3 is Floor3Room and f3 is FloorRoomBase and not (f3 is Floor1Room), "Floor3Room inherits FloorRoomBase and not Floor1Room")
	_assert(f4 is Floor4Room and f4 is FloorRoomBase and not (f4 is Floor1Room), "Floor4Room inherits FloorRoomBase and not Floor1Room")

	for r in rooms:
		_assert(r.has_method(&"on_wave_started") and r.has_method(&"is_gate_open"), "%s exposes on_wave_started() and is_gate_open()" % r.get_script().get_global_name())
		r.call(&"on_wave_started")
		_assert(not bool(r.call(&"is_gate_open", &"ExitDoor_A")), "%s gates start closed" % r.get_script().get_global_name())

	for r in [f2, f3, f4]:
		var has_f1_fields: bool = (&"_fans" in r) or (&"_bales" in r) or (&"_flaps" in r) or (&"_claw" in r)
		_assert(not has_f1_fields, "%s does not inherit Floor 1 _fans/_bales/_flaps/_claw fields" % r.get_script().get_global_name())

	for r in rooms:
		r.queue_free()
	await _step(2)


func _test_legacy_arenas_removed() -> void:
	var deleted_arenas := [
		"res://scenes/test/care_pod_test_arena.tscn",
		"res://scenes/test/compactor_test_arena.tscn",
		"res://scenes/test/mulch_spitter_test_arena.tscn",
		"res://scenes/test/scrap_isopod_test_arena.tscn",
		"res://scenes/test/weed_wacker_test_arena.tscn",
		"res://scenes/test/combat_playground.tscn",
	]
	for path: String in deleted_arenas:
		_assert(not ResourceLoader.exists(path), "Deleted legacy arena absent: %s" % path.get_file())

	var kept_scenes := [
		"res://scenes/test/enemy_test_arena.tscn",
		"res://scenes/test/power_test_arena.tscn",
		"res://scenes/test/audio_test_lab.tscn",
		"res://scenes/test/enemy_test_arena_ui.tscn",
	]
	for path: String in kept_scenes:
		_assert(ResourceLoader.exists(path), "Active test scene exists: %s" % path.get_file())
		var packed := load(path) as PackedScene
		var inst := packed.instantiate() if packed != null else null
		_assert(inst != null, "Active test scene instantiates cleanly: %s" % path.get_file())
		if inst != null:
			inst.free()
