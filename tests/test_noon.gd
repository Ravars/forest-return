extends SceneTree
## Floor 4's Noon: the shade that is drawn protects, open sand burns both sides, cactus breaks and takes its shade
## along, and the test room is playable. Run with --fixed-fps 60.

const ROOM := "res://scenes/rooms/floor4/room_test_noon.tscn"
const RUN := "res://scenes/rooms/floor4_noon_test.tscn"

var _failures := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  [PASS] " if ok else "  [FAIL] ", text)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _run() -> void:
	await _test_burn()
	await _test_charge()
	await _test_room()
	await _test_run()
	print("NOON: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _compactor(room: Node3D, at: Vector3) -> EnemyBase:
	var enemy := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as EnemyBase
	enemy.position = at
	room.add_child(enemy)
	enemy.set_physics_process(false)
	return enemy


func _test_burn() -> void:
	print("-- burning")
	var room := (load(ROOM) as PackedScene).instantiate() as Node3D
	root.add_child(room)
	var noon := room.get_node("NoonCycle") as NoonCycle
	var tank := (load("res://scenes/player/tank/player_tank.tscn") as PackedScene).instantiate() as PlayerTank
	room.add_child(tank)
	tank.set_physics_process(false)
	await _frames(int((noon.start_delay + 1.0) * 60.0))
	_check(noon.phase == NoonCycle.Phase.CALM, "No Noon without enemies")

	var cactus := room.get_node("Props/Saguaro_1") as ShadeCover
	var open_sand := Vector3(0, 0.05, 5)
	var burnt := _compactor(room, Vector3(3, 0.05, 6))
	var way := noon.shade_directions[0].normalized()
	var shade := cactus.global_position + way * 2.2 + Vector3.UP * 0.05
	tank.global_position = open_sand
	noon.call_noon()
	await _frames(int(noon.warning_time * 60.0) - 10)
	var full := tank.health.current_health
	_check(noon.phase == NoonCycle.Phase.WARNING and full == tank.health.max_health, "The warning itself does not hurt")
	_check(cactus.get_node_or_null("ShadeStrip") != null, "Shade is drawn during the warning")
	await _frames(int(noon.flare_time * 60.0) + 20)
	var ticks := roundi(noon.flare_time / noon.burn_interval)
	var lost := full - tank.health.current_health
	_check(is_equal_approx(lost, ticks * tank.damage_taken_from(noon.player_burn)), "Open sand costs the player %.0f in %d ticks" % [lost, ticks])
	_check(is_equal_approx(burnt.health.max_health - burnt.health.current_health, ticks * noon.enemy_burn), "Enemies burn too")
	_check(noon.phase == NoonCycle.Phase.CALM, "Noon ends")

	# The next one comes from the other side, so shade falls the other way.
	var before := noon.toward
	tank.health.current_health = full
	noon.call_noon()
	_check(noon.toward.x * before.x < 0.0, "The sun changes sides")
	tank.global_position = cactus.global_position + noon.toward * 2.2 + Vector3.UP * 0.05
	burnt.global_position = shade
	var enemy_before := burnt.health.current_health
	await _frames(int((noon.warning_time + noon.flare_time) * 60.0) + 20)
	_check(tank.health.current_health == full, "Shade keeps the player safe")
	_check(burnt.health.current_health < enemy_before, "Yesterday's shade is no longer safe")

	noon.call_noon()
	cactus._on_hit(HitData.create(50.0))
	_check(not cactus.is_broken, "A cactus stands up to one blow")
	cactus._on_hit(HitData.create(50.0))
	_check(cactus.is_broken and not noon.is_shaded(cactus.global_position + noon.toward * 2.2), "A broken cactus takes its shade along")
	var rock := room.get_node("Props/Sandstone_1") as ShadeCover
	rock.shatter()
	_check(not rock.is_broken and noon.is_shaded(rock.global_position + noon.toward * 2.2), "Sandstone always stays")
	burnt.health.apply_damage(HitData.create(9999.0))
	await _frames(3)
	_check(noon.phase == NoonCycle.Phase.CALM, "Noon breaks off with the last enemy")
	room.queue_free()
	await _frames(3)


func _test_charge() -> void:
	print("-- charge")
	var room := (load(ROOM) as PackedScene).instantiate() as Node3D
	root.add_child(room)
	var cactus := room.get_node("Props/Saguaro_1") as ShadeCover
	var saw := (load("res://scenes/enemies/weed_wacker/weed_wacker.tscn") as PackedScene).instantiate() as EnemyBase
	saw.position = Vector3(-7.5, 0.05, 0.6)
	room.add_child(saw)
	var tank := (load("res://scenes/player/tank/player_tank.tscn") as PackedScene).instantiate() as PlayerTank
	tank.position = Vector3(4.5, 0.05, -1.4)
	room.add_child(tank)
	tank.set_physics_process(false)
	tank.hurtbox.ignores_hits = true
	# A clear line of sight just past the cactus: it only charges at what it can see.
	saw.global_position = cactus.global_position + Vector3(-5.5, 0.05, 1.5)
	tank.global_position = cactus.global_position + Vector3(4.0, 0.05, 1.5)
	var walked_into_it := false
	for _i in 900:
		await physics_frame
		if cactus.is_broken:
			walked_into_it = saw.state_machine.get_current_state_name() != &"Charge_Run"
			break
	_check(cactus.is_broken and not walked_into_it, "A charging Weed-Wacker flattens a cactus")
	room.queue_free()
	await _frames(3)


func _test_room() -> void:
	print("-- room")
	var room := (load(ROOM) as PackedScene).instantiate() as Node3D
	root.add_child(room)
	await _frames(3)
	var points: Array[Node] = room.get_node("InteriorSlots/EnemySpawns").get_children()
	points.append(room.get_node("InteriorSlots/EntryPoint"))
	points.append_array(room.get_node("Doors").get_children())
	var blocked := ""
	for point in points:
		var shape := CapsuleShape3D.new()
		shape.radius = 0.5
		shape.height = 1.6
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.collision_mask = 1
		query.transform = Transform3D(Basis.IDENTITY, (point as Node3D).global_position + Vector3(0, 0.95, 0))
		if not room.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			blocked += String(point.name) + " "
	_check(blocked.is_empty(), "All %d marked points are clear %s" % [points.size(), blocked])
	room.queue_free()
	await _frames(3)


func _test_run() -> void:
	print("-- test run")
	var run := (load(RUN) as PackedScene).instantiate() as RoomRunManager
	root.add_child(run)
	await _frames(6)
	_check(run.current_room_instance != null and run.get_floor_code() == "FL-04", "The test run loads its room")
	for encounter in run.room_pool.encounter_pool:
		var ok := not encounter.waves.is_empty()
		for wave in encounter.waves:
			for entry in wave.entries:
				ok = ok and entry.enemy_scene != null
		_check(ok, "%s has its enemies" % encounter.encounter_name)
	run.wave_director.trigger_encounter_now()
	await _frames(150)
	_check(run.get_alive_enemy_count() > 0, "A wave drops")
	run.force_win_current_room()
	await _frames(10)
	_check(run.is_room_cleared(), "The room can be cleared")
	run.queue_free()
	await _frames(3)
