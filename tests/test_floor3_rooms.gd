extends SceneTree
## Floor 3 kit: node contract, clear spawns, shared materials, breakables, heat vent, gates in a test run,
## and enemies walking around cover. Parts: rooms | props | cover. Run with --fixed-fps 60.

const ROOMS := ["room_01_orangery_court", "room_02_lotus_gallery", "room_03_prism_walk", "room_04_sun_cross", "room_05_flytrap_vivarium", "room_06_heart_nave"]
const BOSS := "room_boss_rotunda"
const DIR := "res://scenes/rooms/floor3/%s.tscn"
const PROP := "res://scenes/environment/floor3/%s.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"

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


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "rooms" in parts:
		await _test_contract()
	if parts.is_empty() or "props" in parts:
		await _test_props()
		await _test_gates()
	if parts.is_empty() or "cover" in parts:
		await _test_around_cover()
	print("FLOOR 3 ROOMS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _open_stage(floor_too: bool) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	if floor_too:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(60, 1, 60)
		col.shape = box
		col.position.y = -0.5
		body.add_child(col)
		_stage.add_child(body)
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_tank.position = Vector3(0, 0.05, 0)
	_stage.add_child(_tank)


func _close_stage() -> void:
	_stage.queue_free()
	await _frames(3)


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	_stage.add_child(node)
	return node


func _test_contract() -> void:
	print("-- rooms")
	for id: String in ROOMS + [BOSS]:
		var room := (load(DIR % id) as PackedScene).instantiate() as Node3D
		root.add_child(room)
		await _frames(3)
		var needed := ["InteriorSlots/EntryPoint", "InteriorSlots/EnemySpawns", "InteriorSlots/CoverSlots", "InteriorSlots/BreakableSlots", "Collision/FloorBody", "Collision/WallBody", "Collision/CoverBody"]
		var points: Array[Node] = room.get_node("InteriorSlots/EnemySpawns").get_children()
		points.append(room.get_node("InteriorSlots/EntryPoint"))
		if id == BOSS:
			needed.append_array(["InteriorSlots/BossSpawn", "InteriorSlots/TendrilSlots/TendrilSlot_06"])
			points.append_array(room.get_node("InteriorSlots/TendrilSlots").get_children())
		else:
			needed.append_array(["Doors/ExitDoor_A_Marker", "Doors/ExitDoor_B_Marker", "Doors/Gate_ExitDoor_A", "Doors/Gate_ExitDoor_B"])
			points.append(room.get_node("Doors/ExitDoor_A_Marker"))
			points.append(room.get_node("Doors/ExitDoor_B_Marker"))
		var missing := ""
		for path: String in needed:
			if room.get_node_or_null(path) == null:
				missing += path + " "
		_check(room is Floor3Room and missing.is_empty(), "%s has every required node %s" % [id, missing])
		var space := room.get_world_3d().direct_space_state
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
		_check(blocked.is_empty(), "%s: all %d marked points stand on clear floor %s" % [id, points.size(), blocked])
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


func _test_props() -> void:
	print("-- props")
	_open_stage(true)
	await _frames(4)
	_tank.health.current_health = 50.0
	for id: String in ["porcelain_urn", "nectar_canister", "lotus_bell", "orchid_stand"]:
		var prop := _add(PROP % id, Vector3(5, 0, 0)) as BreakableProp
		await _frames(2)
		var before := _tank.health.current_health
		prop._hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, _tank))
		_check(prop.is_broken, "A hit breaks the %s" % id)
		var gained := _tank.health.current_health - before
		_check(is_equal_approx(gained, 8.0 if id == "lotus_bell" else 0.0), "%s heals %.0f" % [id, gained])
		await _frames(110)
		_check(not is_instance_valid(prop), "%s cleans itself up" % id)
	var vent := _add(PROP % "heat_vent", Vector3(-6, 0, 0)) as PressureVent
	var enemy := _add(COMPACTOR, Vector3(-6, 0, 0)) as EnemyBase
	enemy.set_physics_process(false)
	enemy.health.max_health = 500.0
	enemy.health.current_health = 500.0
	await _frames(3)
	vent.strike(_tank)
	await _frames(50)
	_check(enemy.health.current_health < 500.0, "A struck heat vent burns the enemy on it")
	await _close_stage()


func _test_gates() -> void:
	print("-- gates in the test run")
	var run := (load("res://scenes/rooms/floor3_run.tscn") as PackedScene).instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	root.add_child(run)
	await _frames(6)
	_check(run.get_floor_code() == "FL-03" and run.room_pool.room_scenes.size() == 6, "Floor 3 pool holds six rooms")
	var room := run.current_room_instance as Floor3Room
	_check(room != null and not room.is_gate_open(&"ExitDoor_A") and not room.is_gate_open(&"ExitDoor_B"), "Gates start shut")
	room.on_wave_started()
	run.force_win_current_room()
	await _frames(50)
	_check(room.is_gate_open(&"ExitDoor_A") and room.is_gate_open(&"ExitDoor_B"), "Gates open once the room is cleared")
	run.queue_free()
	await _frames(4)


## One walker behind every solid piece of cover in every room.
func _test_around_cover() -> void:
	print("-- walking around cover")
	for id: String in ROOMS:
		var count := ((load(DIR % id) as PackedScene).instantiate() as Node3D)
		var covers := count.get_node("InteriorSlots/CoverSlots").get_child_count()
		count.free()
		for index in covers:
			_open_stage(false)
			var room := _add(DIR % id, Vector3.ZERO)
			for prop in room.get_node("Props").get_children():
				prop.queue_free()
			await _frames(2)
			var cover := (room.get_node("InteriorSlots/CoverSlots").get_child(index) as Node3D).global_position
			_tank.global_position = cover + Vector3(0, 0.1, 2.2)
			_tank.set_physics_process(false)
			var enemy := _add(COMPACTOR, cover + Vector3(0, 0.1, -2.4)) as EnemyBase
			enemy.sensor.set_target(_tank, true)
			var best := 99.0
			for _i in 420:
				await physics_frame
				if not is_instance_valid(enemy):
					break
				best = minf(best, Vector2(enemy.global_position.x - _tank.global_position.x, enemy.global_position.z - _tank.global_position.z).length())
				if best < 1.7:
					break
			_check(best < 1.9, "%s cover %d: a compactor behind it reaches the player (closest %.2f m)" % [id, index + 1, best])
			await _close_stage()
