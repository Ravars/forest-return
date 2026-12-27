extends SceneTree
## Floor 1 room overhaul: node contract, clear spawns, breakables, crusher pit, gates, and
## enemies finding their way around cover. Run with --fixed-fps 60.

const ROOMS := ["room_01_square", "room_02_wide_rect", "room_03_l_shape", "room_04_cross", "room_05_t_shape", "room_06_crusher_hall", "room_07_trashbin_expanse"]
const DIR := "res://scenes/rooms/floor1/%s.tscn"
const PROP := "res://scenes/environment/floor1/%s.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const WEED_WACKER := "res://scenes/enemies/weed_wacker/weed_wacker.tscn"

var _failures := 0
var _stage: Node3D
var _tank: PlayerTank


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  [PASS] " if ok else "  [FAIL] ", text)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _open_stage(with_player: Vector3) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	col.shape = box
	col.position.y = -0.5
	body.add_child(col)
	_stage.add_child(body)
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_tank.position = with_player
	_stage.add_child(_tank)
	await _frames(4)


func _close_stage() -> void:
	_stage.queue_free()
	await _frames(3)


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	_stage.add_child(node)
	return node


func _run() -> void:
	await _test_contract()
	await _test_breakables()
	await _test_charge_through()
	await _test_pit()
	await _test_gates()
	await _test_around_cover()
	print("FLOOR 1 ROOMS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_contract() -> void:
	print("-- rooms")
	for id: String in ROOMS:
		var room := (load(DIR % id) as PackedScene).instantiate() as Node3D
		root.add_child(room)
		await _frames(3)
		var missing := ""
		for path: String in ["InteriorSlots/EntryPoint", "InteriorSlots/EnemySpawns", "InteriorSlots/CoverSlots", "InteriorSlots/BreakableSlots", "Doors/ExitDoor_A_Marker", "Doors/ExitDoor_B_Marker", "Collision/FloorBody", "Collision/WallBody", "Collision/CoverBody"]:
			if room.get_node_or_null(path) == null:
				missing += path + " "
		_check(room is Floor1Room and missing.is_empty(), "%s has every required node %s" % [id, missing])
		var space := room.get_world_3d().direct_space_state
		var points: Array[Node] = room.get_node("InteriorSlots/EnemySpawns").get_children()
		points.append(room.get_node("InteriorSlots/EntryPoint"))
		points.append(room.get_node("Doors/ExitDoor_A_Marker"))
		points.append(room.get_node("Doors/ExitDoor_B_Marker"))
		var blocked := ""
		for point in points:
			var at := (point as Node3D).global_position
			var shape := CapsuleShape3D.new()
			shape.radius = 0.5
			shape.height = 1.6
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.collision_mask = 1
			query.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.95, 0))
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN, 1)
			if not space.intersect_shape(query, 1).is_empty() or space.intersect_ray(ray).is_empty():
				blocked += String(point.name) + " "
		_check(blocked.is_empty(), "%s: entry, doors and %d spawns stand on clear floor %s" % [id, points.size() - 3, blocked])
		var bare := ""
		for node in room.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i)
				if mat == null or (mat.resource_path.contains(".glb") and (node as MeshInstance3D).material_override == null):
					bare += "%s " % node.name
		_check(bare.is_empty(), "%s: every surface uses a shared material %s" % [id, bare])
		room.free()
		await _frames(2)


func _test_breakables() -> void:
	print("-- breakables")
	await _open_stage(Vector3(0, 0, 0))
	# A real light attack.
	var crate := _add(PROP % "scrap_crate", Vector3(0, 0, -1.7)) as BreakableProp
	_tank.rotation.y = 0.0
	await _frames(4)
	_tank.input_controller.press_simulated_action(&"attack_light")
	await _frames(2)
	_tank.input_controller.release_simulated_action(&"attack_light")
	await _frames(45)
	_check(not is_instance_valid(crate) or crate.is_broken, "A light attack smashes a crate")
	# Oil barrel hurts enemies around it, not the player.
	var enemy := _add(COMPACTOR, Vector3(8.0, 0, 0)) as EnemyBase
	var far := _add(COMPACTOR, Vector3(15.0, 0, 0)) as EnemyBase
	var barrel := _add(PROP % "oil_barrel", Vector3(6.4, 0, 0)) as BreakableProp
	await _frames(3)
	var hp := enemy.health.current_health
	var tank_hp := _tank.health.current_health
	barrel.shatter(_tank)
	await _frames(2)
	_check(enemy.health.current_health < hp, "Oil barrel blast hurts an enemy next to it (%.0f -> %.0f)" % [hp, enemy.health.current_health])
	_check(is_equal_approx(far.health.current_health, far.health.max_health), "Enemies out of range are untouched")
	_check(is_equal_approx(_tank.health.current_health, tank_hp), "The blast does not hurt the player")
	enemy.queue_free()
	far.queue_free()
	# Terrarium heals whoever broke it.
	_tank.health.current_health = 50.0
	var jar := _add(PROP % "terrarium", Vector3(-6, 0, 0)) as BreakableProp
	await _frames(2)
	jar.shatter(_tank)
	jar.shatter(_tank)
	_check(is_equal_approx(_tank.health.current_health, 58.0), "A terrarium heals 8 once (%.1f)" % _tank.health.current_health)
	await _frames(110)
	_check(not is_instance_valid(jar), "Broken props clean themselves up")
	await _close_stage()


func _test_charge_through() -> void:
	print("-- charge through clutter")
	await _open_stage(Vector3(0, 0, 9))
	var ww := _add(WEED_WACKER, Vector3(0, 0, -6)) as EnemyBase
	var crate := _add(PROP % "scrap_crate", Vector3(0, 0, -1)) as BreakableProp
	await _frames(4)
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.BACK})
	var crashed := false
	for _i in 90:
		await physics_frame
		if String(ww.state_machine.get_current_state_name()).begins_with("WallCrash"):
			crashed = true
		if crate == null or not is_instance_valid(crate) or crate.is_broken:
			break
	_check(not is_instance_valid(crate) or crate.is_broken, "A Weed-Wacker charge ploughs through a crate")
	_check(not crashed, "It does not count as a wall crash")
	await _close_stage()


func _test_pit() -> void:
	print("-- crusher pit")
	await _open_stage(Vector3(0, 0, 9))
	var pit := _add(PROP % "crusher_pit", Vector3.ZERO) as CrusherPit
	var crushed: Array = []
	pit.enemy_crushed.connect(func(e: EnemyBase) -> void: crushed.append(e))
	var walker := _add(COMPACTOR, Vector3(0, 0, -5)) as EnemyBase
	walker.sensor.set_target(_tank, true)
	var closest := 0.0
	for _i in 240:
		await physics_frame
		if is_instance_valid(walker) and not walker.is_player_body_passthrough_active():
			var p := walker.global_position
			closest = maxf(closest, 1.5 - maxf(absf(p.x), absf(p.z)))
	_check(crushed.is_empty() and is_instance_valid(walker) and not walker.health.is_dead, "A walking enemy never falls in (deepest %.2f m)" % closest)
	_check(is_instance_valid(walker) and walker.global_position.z > 2.0, "It walks around the pit to the player (z=%.1f)" % walker.global_position.z)
	walker.queue_free()
	var victim := _add(COMPACTOR, Vector3(0, 0, -2.6)) as EnemyBase
	await _frames(4)
	victim.global_position = Vector3(0, victim.global_position.y, -2.3)
	victim.hurtbox.receive_hit(HitData.create(4.0, HitData.HitStrength.HEAVY, 14.0, Vector3(0, 0, 1), _tank, 60.0, false))
	await _frames(40)
	_check(crushed.size() == 1 and (not is_instance_valid(victim) or victim.health.is_dead), "An enemy knocked into the pit is crushed")
	# Player walks in.
	_tank.health.current_health = _tank.health.max_health
	_tank.global_position = Vector3(0, 0.05, 1.2)
	await _frames(3)
	var after := _tank.health.current_health
	_check(after < _tank.health.max_health, "Standing in the pit hurts the player (%.0f)" % after)
	await _frames(40)
	_check(maxf(absf(_tank.global_position.x), absf(_tank.global_position.z)) > 1.5, "and throws them back out")
	_check(is_equal_approx(_tank.health.current_health, after), "One bite only")
	await _close_stage()


func _test_gates() -> void:
	print("-- gates in a run")
	var run := (load("res://scenes/rooms/floor1_run.tscn") as PackedScene).instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	root.add_child(run)
	await _frames(6)
	_check(run.room_pool.room_scenes.size() == 7, "Floor 1 pool holds seven combat rooms")
	var room := run.current_room_instance as Floor1Room
	_check(room != null and not room.is_gate_open(&"ExitDoor_A") and not room.is_gate_open(&"ExitDoor_B"), "Gates start shut")
	room.rattle_chutes()
	run.force_win_current_room()
	await _frames(50)
	_check(room.is_gate_open(&"ExitDoor_A") and room.is_gate_open(&"ExitDoor_B"), "Gates open once the room is cleared")
	var upper := room.get_node("Doors/Gate_ExitDoor_A").find_child("Gate_Upper", true, false) as Node3D
	_check(upper.position.y > 1.5, "The gate has moved out of the way (%.2f)" % upper.position.y)
	run.queue_free()
	await _frames(4)


func _test_around_cover() -> void:
	print("-- walking around cover")
	for id: String in ["room_01_square", "room_02_wide_rect", "room_06_crusher_hall", "room_07_trashbin_expanse"]:
		await _open_stage(Vector3(0, 40, 0))
		_stage.get_child(0).queue_free()
		var room := _add(DIR % id, Vector3.ZERO)
		await _frames(2)
		var pillar := (room.get_node("InteriorSlots/CoverSlots/CoverSlot_01") as Node3D).global_position
		_tank.global_position = pillar + Vector3(0, 0.1, 2.0)
		_tank.set_physics_process(false)
		var enemy := _add(COMPACTOR, pillar + Vector3(0, 0.1, -2.6)) as EnemyBase
		enemy.sensor.set_target(_tank, true)
		var best := 99.0
		for _i in 360:
			await physics_frame
			if not is_instance_valid(enemy):
				break
			best = minf(best, Vector2(enemy.global_position.x - _tank.global_position.x, enemy.global_position.z - _tank.global_position.z).length())
			if best < 1.6:
				break
		_check(best < 1.8, "%s: a compactor behind a pillar reaches the player (closest %.2f m)" % [id, best])
		await _close_stage()
