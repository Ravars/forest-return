extends SceneTree
## Checks the Floor 1 furnace bay: layout contract, clear fighting space and scenery reactions.

var _failed := 0


func _init() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var arena := (load("res://scenes/rooms/floor1_boss_fight.tscn") as PackedScene).instantiate() as HarvesterBossArenaController
	arena.auto_change_scene_on_elevator = false
	root.add_child(arena)
	await _frames(4)
	var room := arena.get_node("RoomBoss_Harvester") as HarvesterArenaDressing
	var boss := arena.boss
	_check(room != null and boss != null, "Furnace bay loads with its dressing script and boss")
	_check(room.boss == boss, "Dressing finds the boss")

	for path: String in ["BossMarkers/EntryPoint", "BossMarkers/BossSpawn", "BossMarkers/ElevatorExitMarker", "Collision/ElevatorGateBlocker/ElevatorGateCol"]:
		_check(room.has_node(path), "Room keeps " + path)
	_check(arena.heated_grates.size() == 4, "Four heated grates are wired")

	# Pillars give cover, the middle and the safe cross between the grates stay open.
	_check(_blocked(room, Vector3(-9, 0.9, 1.5), Vector3(-3, 0.9, 1.5)), "West pillar blocks a shot")
	_check(_blocked(room, Vector3(9, 0.9, 1.5), Vector3(3, 0.9, 1.5)), "East pillar blocks a shot")
	_check(not _blocked(room, Vector3(0, 0.9, -5.6), Vector3(0, 0.9, 9.5), [boss, arena.player]), "Centre lane is open end to end")
	_check(not _blocked(room, Vector3(-4.8, 0.9, 1.6), Vector3(4.8, 0.9, 1.6), [boss, arena.player]), "Cross lane is open")
	for angle in range(0, 360, 5):
		var dir := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(angle))
		if not _blocked(room, Vector3(0, 0.9, 6.0), Vector3(0, 0.9, 6.0) + dir * 40.0, [boss, arena.player]):
			_check(false, "Arena is sealed (gap at %d degrees)" % angle)
	for grate in arena.heated_grates:
		var half := grate.grate_size.x * 0.5
		_check(absf(grate.global_position.x) - half >= 1.0, "Safe lane beside " + String(grate.get_parent().name))

	_check(room.heat < 0.4 and not _shown(room, "Bloom_Plant") and _shown(room, "Lift_Gate"), "Bay starts smouldering, dormant and locked")
	var claw := room.find_child("Crane_Claw", true, false) as Node3D
	room.jolt(1.0)
	await _frames(12)
	_check(claw.rotation.length() > 0.05, "Overhead claw swings after a slam")
	room.scar_pillar_near(Vector3(-4.0, 0, 1.5))
	_check(room.scarred_pillars == 1 and _shown(room, "Pillar_W_Scars") and not _shown(room, "Pillar_E_Scars"), "Only the pillar that was hit is scarred")

	boss.phase2_started.emit()
	await _frames(90)
	var jaw := room.find_child("Furnace_JawUpper", true, false) as Node3D
	_check(room.heat > 0.6 and jaw.scale.y < 0.5, "Phase 2 opens the smelter and raises the heat")

	boss.died.emit(boss)
	boss.plant_liberated.emit(boss)
	await _frames(170)
	var gate := room.find_child("Lift_Gate", true, false) as Node3D
	_check(room.heat < 0.05, "Furnace cools after defeat")
	_check(_shown(room, "Bloom_Plant") and _shown(room, "Bloom_FloorVines"), "Plant blooms on the pedestal")
	_check(gate.scale.z < 0.2 and arena.elevator_unlocked, "Lift gate folds open")
	_check((room.get_node("Collision/ElevatorGateBlocker/ElevatorGateCol") as CollisionShape3D).disabled, "Way to the lift is clear")

	arena.queue_free()
	await _frames(2)
	print("test_harvester_arena: %s" % ("PASS" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _shown(room: Node, mesh_name: String) -> bool:
	return (room.find_child(mesh_name, true, false) as Node3D).visible


func _blocked(room: Node3D, from: Vector3, to: Vector3, ignore: Array = []) -> bool:
	var query := PhysicsRayQueryParameters3D.create(room.to_global(from), room.to_global(to), 1)
	var rids: Array[RID] = []
	for body: Variant in ignore:
		rids.append((body as CollisionObject3D).get_rid())
	query.exclude = rids
	return not room.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _check(ok: bool, label: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + label)
	if not ok:
		_failed += 1
