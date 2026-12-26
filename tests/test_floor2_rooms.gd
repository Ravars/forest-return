extends SceneTree
## Floor 2 room overhaul: node contract, clear spawns, breakables, pressure vent, gates, and
## enemies finding their way around cover. Run with --fixed-fps 60.

const ROOMS := ["room_01_lab_square", "room_02_grow_hall", "room_03_l_conduit", "room_04_cross_atrium", "room_05_t_incubator", "room_06_pressure_hall"]
const DIR := "res://scenes/rooms/floor2/%s.tscn"
const PROP := "res://scenes/environment/floor2/%s.tscn"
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
	await _test_vent()
	await _test_gates()
	await _test_around_cover()
	print("FLOOR 2 ROOMS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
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
		_check(room is Floor2Room and missing.is_empty(), "%s has every required node %s" % [id, missing])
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
	var crate := _add(PROP % "flask_crate", Vector3(0, 0, -1.7)) as BreakableProp
	_tank.rotation.y = 0.0
	await _frames(4)
	_tank.input_controller.press_simulated_action(&"attack_light")
	await _frames(2)
	_tank.input_controller.release_simulated_action(&"attack_light")
	await _frames(45)
	_check(not is_instance_valid(crate) or crate.is_broken, "A light attack smashes a flask crate")
	# A fresh player: the swing above would still be breaking things.
	await _close_stage()
	await _open_stage(Vector3(0, 0, 0))
	var shelf := _add(PROP % "herb_shelf", Vector3(-9, 0, 0)) as BreakableProp
	await _frames(2)
	shelf.shatter(_tank)
	_check(shelf.is_broken, "A herb shelf breaks")
	# The canister bursts, then its spill keeps working. Players are spared by both.
	var enemy := _add(COMPACTOR, Vector3(8.0, 0, 0)) as EnemyBase
	var far := _add(COMPACTOR, Vector3(15.0, 0, 0)) as EnemyBase
	enemy.sensor.set_physics_process(false)
	var can := _add(PROP % "sap_canister", Vector3(6.6, 0, 0)) as BreakableProp
	_tank.global_position = Vector3(5.6, 0.05, 0.6)
	await _frames(3)
	var hp := enemy.health.current_health
	var tank_hp := _tank.health.current_health
	can.shatter(_tank)
	await _frames(2)
	var after_burst := enemy.health.current_health
	_check(after_burst < hp, "Sap canister burst hurts an enemy next to it (%.0f -> %.0f)" % [hp, after_burst])
	var puddles := get_nodes_in_group(AcidMossPuddle.GROUP)
	_check(puddles.size() == 1 and (puddles[0] as AcidMossPuddle).serves_player, "and leaves one gold spill")
	enemy.global_position = Vector3(6.6, enemy.global_position.y, 0)
	enemy.set_physics_process(false)
	await _frames(80)
	_check(enemy.health.current_health < after_burst, "The spill eats at an enemy standing in it (%.0f -> %.0f)" % [after_burst, enemy.health.current_health])
	_check(is_equal_approx(far.health.current_health, far.health.max_health), "Enemies out of range are untouched")
	_check(is_equal_approx(_tank.health.current_health, tank_hp), "Neither burst nor spill hurts the player")
	enemy.queue_free()
	far.queue_free()
	_tank.health.current_health = 50.0
	var pod := _add(PROP % "seed_pod", Vector3(-6, 0, 0)) as BreakableProp
	await _frames(2)
	pod.shatter(_tank)
	pod.shatter(_tank)
	_check(is_equal_approx(_tank.health.current_health, 58.0), "A seed pod heals 8 once (%.1f)" % _tank.health.current_health)
	await _frames(110)
	_check(not is_instance_valid(pod), "Broken props clean themselves up")
	await _close_stage()


func _test_vent() -> void:
	print("-- pressure vent")
	await _open_stage(Vector3(0, 0, 0.9))
	var vent := _add(PROP % "pressure_vent", Vector3.ZERO) as PressureVent
	vent.start_delay = 0.2
	vent._timer = 0.2
	var blasts: Array = []
	vent.erupted.connect(func(by_player: bool) -> void: blasts.append(by_player))
	await _frames(60)
	_check(vent.phase == PressureVent.Phase.IDLE, "Stays shut while no enemy is around")
	# A struck vent spares the player and hits the enemy harder.
	var enemy := _add(COMPACTOR, Vector3(0, 0, -1.0)) as EnemyBase
	enemy.set_physics_process(false)
	enemy.health.max_health = 500.0
	enemy.health.current_health = 500.0
	vent._timer = 99.0
	await _frames(3)
	var tank_hp := _tank.health.current_health
	vent._hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, _tank))
	_check(vent.phase == PressureVent.Phase.WARNING and vent.is_players_blast(), "Striking it sets it off")
	_check(not vent.strike(_tank), "A second strike does nothing")
	await _frames(50)
	var struck := 500.0 - enemy.health.current_health
	_check(blasts == [true] and struck > 0.0, "The struck blast hurts the enemy on it (%.0f)" % struck)
	_check(is_equal_approx(_tank.health.current_health, tank_hp), "and spares the player")
	_check(not is_instance_valid(vent._marker), "Its floor warning goes away with the blast")
	await _frames(60)
	_check(not vent.strike(_tank), "It needs time before it can be struck again")
	# On its own timer it hurts both.
	enemy.health.current_health = 500.0
	enemy.global_position = Vector3(0, enemy.global_position.y, -1.0)
	_tank.global_position = Vector3(0, 0.05, 0.9)
	vent._timer = 0.05
	await _frames(20)
	_check(vent.phase == PressureVent.Phase.WARNING and not vent.is_players_blast(), "It warns before blowing by itself")
	_check(is_equal_approx(_tank.health.current_health, tank_hp), "The warning does no damage")
	await _frames(70)
	var timed := 500.0 - enemy.health.current_health
	_check(blasts == [true, false] and _tank.health.current_health < tank_hp, "The timed blast hurts the player (%.0f)" % (tank_hp - _tank.health.current_health))
	_check(timed > 0.0 and timed < struck, "and hurts enemies less than a struck one (%.0f < %.0f)" % [timed, struck])
	await _close_stage()


func _test_gates() -> void:
	print("-- gates in a run")
	var run := (load("res://scenes/rooms/floor2_run.tscn") as PackedScene).instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	root.add_child(run)
	await _frames(6)
	_check(run.room_pool.room_scenes.size() == 6, "Floor 2 pool holds six combat rooms")
	var room := run.current_room_instance as Floor2Room
	_check(room != null and not room.is_gate_open(&"ExitDoor_A") and not room.is_gate_open(&"ExitDoor_B"), "Gates start shut")
	room.on_wave_started()
	run.force_win_current_room()
	await _frames(50)
	_check(room.is_gate_open(&"ExitDoor_A") and room.is_gate_open(&"ExitDoor_B"), "Gates open once the room is cleared")
	var upper := room.get_node("Doors/Gate_ExitDoor_A").find_child("Gate_Upper", true, false) as Node3D
	_check(upper.position.y > 1.5, "The gate has moved out of the way (%.2f)" % upper.position.y)
	run.queue_free()
	await _frames(4)


func _test_around_cover() -> void:
	print("-- walking around cover")
	for id: String in ["room_01_lab_square", "room_02_grow_hall", "room_06_pressure_hall"]:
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
	# Wide, low cover: the Aegis-Canister used to roll against a grow bed for good.
	await _open_stage(Vector3(0, 40, 0))
	_stage.get_child(0).queue_free()
	var incubator := _add(DIR % "room_05_t_incubator", Vector3.ZERO)
	await _frames(2)
	var bed := (incubator.get_node("InteriorSlots/CoverSlots/CoverSlot_02") as Node3D).global_position
	_tank.global_position = bed + Vector3(0, 0.1, 1.8)
	_tank.set_physics_process(false)
	var aegis := _add("res://scenes/enemies/aegis_canister/aegis_canister.tscn", bed + Vector3(0.3, 0.1, -2.4)) as AegisCanisterEnemy
	aegis.sensor.set_target(_tank, true)
	var passed := false
	for _i in 480:
		await physics_frame
		if absf(aegis.global_position.x - bed.x) > 1.9 or aegis.global_position.z > bed.z:
			passed = true
			break
	_check(passed, "An Aegis-Canister rolls around a grow bed (ended at %s)" % (aegis.global_position - bed).snapped(Vector3.ONE * 0.1))
	await _close_stage()
