extends SceneTree
## Damage rules, room-clear beat, trap shutdown, open holes, camera, wall cutout and repeat boss kills.

const FLOOR := "res://scenes/test/enemy_test_arena.tscn"
const FORMS: Array[String] = [
	"res://scenes/player/tank/player_tank.tscn", "res://scenes/player/rose/player_rose.tscn",
	"res://scenes/player/stalker/player_stalker.tscn",
]

var _failed: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await _test_damage()
	await _test_guard()
	await _test_beat()
	await _test_traps()
	await _test_holes()
	await _test_camera()
	_test_cutout()
	await _test_repeat_kill()
	print("GAMEPLAY FEEL: %s" % ("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	_failed += int(not ok)


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	world.add_child(body)
	return world


func _test_damage() -> void:
	print("-- five strong hits, ten light ones")
	for path in FORMS:
		var world := _world()
		var hero := (load(path) as PackedScene).instantiate() as PlayerBase
		world.add_child(hero)
		await _frames(3)
		for kind: Array in [[22.0, 5], [10.0, 10]]:
			hero.health.initialize(hero.stats.max_health)
			var hits := 0
			while not hero.health.is_dead and hits < 40:
				hero._spared_remaining = 0.0
				hero.health.apply_damage(hero.rate_hit(HitData.create(kind[0])))
				hits += 1
			_check(hits == kind[1], "%s falls to %d hits of %.0f (%d)" % [path.get_file(), kind[1], kind[0], hits])
		world.free()
	var world2 := _world()
	var tank := (load(FORMS[0]) as PackedScene).instantiate() as PlayerBase
	world2.add_child(tank)
	await _frames(3)
	var before := tank.health.current_health
	tank.hurtbox.receive_hit(HitData.create(20.0))
	tank.hurtbox.receive_hit(HitData.create(20.0))
	_check(is_equal_approx(before - tank.health.current_health, before * 0.2), "Two strong hits at once count as one")
	await _frames(40)
	tank.hurtbox.receive_hit(HitData.create(20.0))
	_check(is_equal_approx(before - tank.health.current_health, before * 0.4), "The next one lands")
	tank.hurtbox.receive_hit(HitData.create(9999.0))
	_check(tank.health.is_dead, "A lethal hit is never held back")
	world2.free()


func _test_guard() -> void:
	print("-- boss guard")
	var world := _world()
	var boss := (load("res://scenes/enemies/harvester/harvester_boss.tscn") as PackedScene).instantiate() as HarvesterBoss
	boss.skip_intro = true
	world.add_child(boss)
	await _frames(6)
	boss.ai.break_poise()
	_check(boss.guard.blocks_poise() and boss.guard.wants_room(3.0) and not boss.guard.wants_room(30.0), "After a stagger it wants room, if someone is close")
	var hit := HitData.create(1.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null, 9999.0)
	await _frames(int(boss.boss_data.overheat_stagger_duration * 60.0) + 20)
	_check(not boss.ai.handle_poise_damage(hit), "No second stagger right after the first")
	await _frames(int(BossGuard.POISE_REST * 60.0))
	_check(boss.ai.handle_poise_damage(hit), "Later it can be staggered again")
	boss.guard.raise_for(0.5)
	boss.health.current_health = 500.0
	boss.health.apply_damage(HitData.create(40.0))
	var guarded := 500.0 - boss.health.current_health
	await _frames(45)
	boss.health.current_health = 500.0
	boss.health.apply_damage(HitData.create(40.0))
	var open := 500.0 - boss.health.current_health
	_check(is_equal_approx(guarded, open * BossGuard.DAMAGE_SCALE) and not boss.guard.is_up(), "The guard takes most of a blow, then drops")
	world.free()


func _test_beat() -> void:
	print("-- room clear beat")
	var world := _world()
	_check(RoomClearBeat.play(world) == null, "Skipped headless")
	var beat := RoomClearBeat.play(world, true)
	await process_frame
	_check(Engine.time_scale < 0.3, "Time slows down (%.2f)" % Engine.time_scale)
	var from := Time.get_ticks_msec()
	while Engine.time_scale < 1.0 and Time.get_ticks_msec() - from < 4000:
		await process_frame
	var took := (Time.get_ticks_msec() - from) / 1000.0
	_check(took > 0.9 and took < 2.0, "And comes back within two seconds (%.2f)" % took)
	beat.free()
	RoomClearBeat.play(world, true)
	world.free()
	_check(is_equal_approx(Engine.time_scale, 1.0), "Leaving the room gives time back")


func _test_traps() -> void:
	print("-- traps shut down")
	var world := _world()
	var pit := (load("res://scenes/environment/floor1/crusher_pit.tscn") as PackedScene).instantiate() as CrusherPit
	world.add_child(pit)
	var vents: Array[PressureVent] = []
	for path in RoomTraps.DEFAULT_TRAPS:
		var vent := (load(path) as PackedScene).instantiate() as PressureVent
		vent.position = Vector3(6.0 + 5.0 * vents.size(), 0.0, 0.0)
		world.add_child(vent)
		vents.append(vent)
	var tank := (load(FORMS[0]) as PackedScene).instantiate() as PlayerBase
	tank.position = Vector3(0, 0.1, 5)
	world.add_child(tank)
	await _frames(4)
	vents[0].trigger(0.2)
	RoomTraps.shut_down(world)
	var full := tank.health.current_health
	for spot in [pit.position, vents[0].position, vents[1].position, vents[2].position]:
		tank.global_position = spot + Vector3.UP * 0.1
		await _frames(30)
	_check(tank.health.current_health == full, "None of them hurts any more")
	_check(not vents[0].strike(tank) and not vents[1].trigger(0.1), "Nothing sets them off again")
	_check(pit.has_node(^"SafePlate_L") and pit.has_node(^"SafeRing") and vents[2].has_node(^"SafeRing"), "And they show it")
	await _frames(60)
	_check(is_zero_approx(pit.roller_speed), "The rollers stand still")
	world.free()


func _test_holes() -> void:
	print("-- open holes")
	var world := _world()
	var hole := StaticBody3D.new()
	hole.collision_layer = EnemyBase.HOLE_LAYER
	hole.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4.4, 4)
	shape.shape = box
	shape.position.y = 2.2
	hole.add_child(shape)
	world.add_child(hole)
	var tank := (load(FORMS[0]) as PackedScene).instantiate() as PlayerBase
	tank.position = Vector3(0, 0.1, 5)
	world.add_child(tank)
	var enemy := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as EnemyBase
	enemy.position = Vector3(0, 0.1, -5)
	world.add_child(enemy)
	await _frames(4)
	_check(tank.test_move(tank.global_transform, Vector3(0, 0, -3)), "The player does not walk in (mask %d, at %s)" % [tank.collision_mask, tank.global_position])
	_check(enemy.test_move(enemy.global_transform, Vector3(0, 0, 3)), "Nor does an enemy (mask %d, at %s)" % [enemy.collision_mask, enemy.global_position])
	tank.set_ghosting(true)
	_check(tank.test_move(tank.global_transform, Vector3(0, 0, -3)), "Nor dashes in")
	tank.set_ghosting(false)
	var hook := MagneticChainHook.new()
	world.add_child(hook)
	_check(hook.collision_mask & EnemyBase.HOLE_LAYER == 0, "The chain hook flies over")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 5), Vector3(0, 1, -4), 1)
	_check(world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "So does everything that looks for walls")
	world.free()


func _test_camera() -> void:
	print("-- camera")
	var was := GameSettings.diagonal_camera
	GameSettings.diagonal_camera = true # Whoever runs this may have switched it off.
	var world := _world()
	var tank := (load(FORMS[0]) as PackedScene).instantiate() as PlayerBase
	world.add_child(tank)
	var camera := IsometricFollowCamera.new()
	camera.yaw_degrees = 45.0
	camera.offset = Vector3(0, 15.5, 13)
	world.add_child(camera)
	camera.set_target(tank)
	await _frames(5)
	var away := camera.global_position - tank.global_position
	_check(away.x > 5.0 and is_equal_approx(snappedf(away.x, 0.1), snappedf(away.z, 0.1)), "It looks from the corner, over the low walls")
	GameSettings.diagonal_camera = false
	_check(absf(camera.get_effective_offset().x) < 0.01, "The setting turns it straight")
	GameSettings.diagonal_camera = was
	tank.set_physics_process(false)
	tank.global_position = Vector3(6, 0, 0)
	await _frames(30)
	_check(Vector2(camera.get_focus_point().x - 6.0, camera.get_focus_point().z).length() < 0.15, "It catches up within half a second")
	world.free()


func _test_cutout() -> void:
	print("-- wall cutout")
	for path: String in ["res://scenes/rooms/floor1/room_04_cross.tscn", "res://scenes/rooms/floor3/room_06_heart_nave.tscn"]:
		var room := (load(path) as PackedScene).instantiate() as Node3D
		root.add_child(room)
		var cutout := room.get_node_or_null(^"WallCutout") as WallCutout
		_check(cutout != null and cutout.materials.size() >= 3, "%s: its walls can thin out" % path.get_file())
		_check(WallCutout.attach(room) == null, "Only once")
		room.free()


func _test_repeat_kill() -> void:
	print("-- beating a boss again")
	for known: int in [0, 1]:
		StoryState.set_count(StoryState.BOSS_BEATEN, known, &"harvester")
		var world := _world()
		var boss := (load("res://scenes/enemies/harvester/harvester_boss.tscn") as PackedScene).instantiate() as HarvesterBoss
		boss.skip_intro = true
		world.add_child(boss)
		await _frames(6)
		var freed := [0]
		boss.plant_liberated.connect(func(_b: HarvesterBoss) -> void: freed[0] += 1)
		boss.health.apply_damage(HitData.create(99999.0))
		await _frames(int(BossShutdown.DURATION * 60.0) + 10)
		_check(boss.frees_plant == (known == 0), "Its plant is freed %s" % ("the first time" if known == 0 else "only once"))
		if known == 1:
			_check(freed[0] == 1, "The way out still opens")
			_check(boss.anim_controller.get_current_logical_name() == &"Stagger_Overheat", "It just shuts down")
		world.free()
	StoryState.set_count(StoryState.BOSS_BEATEN, 0, &"harvester")
