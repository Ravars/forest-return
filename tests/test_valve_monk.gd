extends SceneTree
## N17 The Valve-Monk: vent order, safe path, turning it backwards, free wheel, room vents. Run with --fixed-fps 60.

const MONK := "res://scenes/enemies/valve_monk/valve_monk.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const VENT := "res://scenes/environment/floor2/pressure_vent.tscn"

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


func _open() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_stage.add_child(_tank)
	await _frames(4)


func _close() -> void:
	_stage.queue_free()
	await _frames(3)


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = at
	_stage.add_child(body)
	return body


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	_stage.add_child(node)
	return node


func _until(monk: ValveMonkEnemy, state: StringName, limit: int = 400) -> bool:
	for _i in limit:
		if monk.state_machine.get_current_state_name() == state:
			return true
		await physics_frame
	return false


func _hit(damage: float, heavy: bool = false, direction: Vector3 = Vector3.FORWARD) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, direction, _tank)


func _run() -> void:
	await _test_ring()
	await _test_rows_and_layout()
	await _test_turned_back()
	await _test_room_vents()
	print("VALVE-MONK: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_ring() -> void:
	print("-- ring, order, safe path, opening")
	await _open()
	var monk := _add(MONK, Vector3(0, 0, -7)) as ValveMonkEnemy
	await _frames(2)
	for clip: StringName in [&"Idle", &"Walk", &"Valve_Grab", &"Valve_Crank", &"Valve_Reverse", &"Wheel_Spin", &"Hit_React", &"Death"]:
		_check(monk.anim_controller.has_clip(clip), "Has clip %s" % clip)
	_check(await _until(monk, &"Valve_Crank", 600), "Opens a sequence")
	var vents := monk.vents
	_check(vents.points.size() == 7, "Six vents round the player and one under them (%d)" % vents.points.size())
	var order: Array = []
	vents.blasted.connect(func(i: int, _t: bool) -> void: order.append(i))
	var bystander := _add(COMPACTOR, vents.points[1]) as EnemyBase
	bystander.set_physics_process(false)
	var hp := _tank.health.current_health
	# Out through the first vent, once it has blown.
	for _i in 300:
		if order.size() > 0:
			break
		await physics_frame
	var way := vents.points[0] - vents.points[6]
	_tank.global_position = vents.points[6] + way * 1.7
	_check(await _until(monk, &"Wheel_Spin", 300), "Then the wheel runs free")
	_check(order == [0, 1, 2, 3, 4, 5, 6], "Vents blow in their drawn order")
	_check(is_equal_approx(_tank.health.current_health, hp), "Leaving where it has already blown is safe")
	_check(is_equal_approx(bystander.health.current_health, 27.0), "Its own side gets scalded a little (%.0f)" % bystander.health.current_health)
	_check(is_equal_approx(monk.health.damage_multiplier, 1.4), "Free wheel: takes bonus damage")
	_check(await _until(monk, &"Walk", 120) and is_equal_approx(monk.health.damage_multiplier, 1.0), "Then it recovers")
	await _frames(60)
	_check(not is_instance_valid(vents), "Vents clean up after themselves")
	bystander.queue_free()
	var plan := monk.ai.plan_ring(_tank.global_position)
	hp = _tank.health.current_health
	monk.vents = ValveMonkVents.open(monk, plan["points"], plan["times"])
	await _frames(220)
	_check(is_equal_approx(hp - _tank.health.current_health, 14.0), "Standing still costs 14, once (%.0f)" % (hp - _tank.health.current_health))
	await _close()


func _test_rows_and_layout() -> void:
	print("-- rows, blocked spots, taking turns")
	await _open()
	_box(Vector3(2, 3, 2), Vector3(2.7, 1.5, 0))
	var monk := _add(MONK, Vector3(0, 0, -7)) as ValveMonkEnemy
	var second := _add(MONK, Vector3(3, 0, -7)) as ValveMonkEnemy
	await _frames(3)
	monk.sensor.set_target(_tank, true)
	var plan := monk.ai.plan_rows(Vector3.ZERO)
	var points: Array = plan["points"]
	var times: Array = plan["times"]
	_check(points.size() == 8, "Three rows of three, none on top of cover (%d)" % points.size())
	_check(times[0] < times[-1] and points[0].z < points[-1].z, "Rows roll away from the monk, across the player")
	monk.ai.note_cast_started()
	_check(not second.ai.should_cast(), "Two monks do not start together")
	monk.state_machine.transition_to(&"Valve_Crank", {}, true)
	var vents := monk.vents
	await _frames(5)
	var hp := _tank.health.current_health
	monk.hurtbox.receive_hit(_hit(999.0))
	_check(monk.state_machine.get_current_state_name() == &"Death" and vents._over, "Killed, its vents shut")
	await _frames(150)
	_check(is_equal_approx(_tank.health.current_health, hp), "and never blow")
	await _close()


func _test_turned_back() -> void:
	print("-- turned backwards")
	await _open()
	var monk := _add(MONK, Vector3(0, 0, -7)) as ValveMonkEnemy
	await _frames(3)
	monk.sensor.set_target(_tank, true)
	monk.state_machine.transition_to(&"Valve_Crank", {}, true)
	var vents := monk.vents
	var order: Array = []
	vents.blasted.connect(func(i: int, turned: bool) -> void: order.append([i, turned]))
	for _i in 300:
		if order.size() == 3:
			break
		await physics_frame
	var hp := _tank.health.current_health
	var foe := _add(COMPACTOR, vents.points[4]) as EnemyBase
	foe.set_physics_process(false)
	foe.health.max_health = 200.0
	foe.health.current_health = 200.0
	monk.hurtbox.receive_hit(_hit(8.0))
	_check(not vents.is_turned and monk.state_machine.get_current_state_name() == &"Valve_Crank", "One light hit does not turn it")
	monk.hurtbox.receive_hit(_hit(13.0))
	_check(vents.is_turned and monk.state_machine.get_current_state_name() == &"Valve_Reverse", "Enough light hits do")
	order.clear()
	await _until(monk, &"Wheel_Spin", 200)
	_check(order.map(func(e: Array) -> int: return e[0]) == [2, 1, 0, 6, 5, 4, 3], "It runs back from the last vent that blew (%s)" % [order])
	_check(order.all(func(e: Array) -> bool: return e[1]), "All of them gold")
	_check(is_equal_approx(_tank.health.current_health, hp), "Gold vents spare the player standing on one")
	_check(is_equal_approx(foe.health.current_health, 174.0), "and hit enemies for 26 (%.0f left)" % foe.health.current_health)
	await _frames(100)
	_check(monk.state_machine.get_current_state_name() == &"Wheel_Spin", "Turned back, the wheel runs free for longer")
	monk.state_machine.transition_to(&"Valve_Crank", {}, true)
	monk.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.HEAVY, 1.0, Vector3.BACK, foe))
	_check(not monk.vents.is_turned, "Another enemy's hit does not turn it")
	monk.hurtbox.receive_hit(_hit(1.0, true))
	_check(monk.vents.is_turned, "One heavy hit does")
	vents = monk.vents
	monk.hurtbox.receive_hit(_hit(999.0))
	_check(not vents._over, "Killed after that, the gold vents still blow")
	await _close()


func _test_room_vents() -> void:
	print("-- the room's own pressure vents")
	await _open()
	var vent := _add(VENT, Vector3(4, 0, -5)) as PressureVent
	var far := _add(VENT, Vector3(20, 0, 0)) as PressureVent
	var monk := _add(MONK, Vector3(0, 0, -7)) as ValveMonkEnemy
	await _frames(2)
	vent._timer = 99.0
	far._timer = 99.0
	monk.sensor.set_target(_tank, true)
	monk.state_machine.transition_to(&"Valve_Crank", {}, true)
	_check(vent.phase == PressureVent.Phase.WARNING and not vent.is_players_blast(), "A room vent nearby joins in")
	_check(far.phase == PressureVent.Phase.IDLE, "One far away does not")
	await _frames(10)
	monk.hurtbox.receive_hit(_hit(1.0, true))
	_check(vent.is_players_blast(), "Turned back, it becomes the player's too")
	var blasts: Array = []
	vent.erupted.connect(func(by_player: bool) -> void: blasts.append(by_player))
	await _frames(60)
	_check(blasts == [true], "and blows once, in gold")
	await _close()
