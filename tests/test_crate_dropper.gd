extends SceneTree
## N6 The Crate-Dropper: drops, cover, barrels, jolting the load loose, reload window. Run with --fixed-fps 60.

const DROPPER := "res://scenes/enemies/crate_dropper/crate_dropper.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const PIT := "res://scenes/environment/floor1/crusher_pit.tscn"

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


func _until(dropper: CrateDropperEnemy, state: StringName, limit: int = 400) -> bool:
	for _i in limit:
		if dropper.state_machine.get_current_state_name() == state:
			return true
		await physics_frame
	return false


func _hit(damage: float, heavy: bool = false) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, _tank)


func _crates() -> Array:
	return get_nodes_in_group(CrateDropperLoad.CRATE_GROUP).filter(func(n: Node) -> bool: return not (n as BreakableProp).is_broken)


func _run() -> void:
	await _test_drop_cycle()
	await _test_hit_and_barrel()
	await _test_jolt()
	await _test_limits()
	print("CRATE-DROPPER: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_drop_cycle() -> void:
	print("-- drop, dodge, cover, reload")
	await _open()
	var drone := _add(DROPPER, Vector3(0, 0, -6)) as CrateDropperEnemy
	await _frames(2)
	for clip: StringName in [&"Idle", &"Hover_Move", &"Drop_Telegraph", &"Drop_Release", &"Hit_React", &"Death"]:
		_check(drone.anim_controller.has_clip(clip), "Has clip %s" % clip)
	_check(drone.is_loaded and not drone.carries_barrel, "Starts with a crate")
	_check(await _until(drone, &"Drop_Telegraph"), "Marks a landing spot")
	var before := _tank.health.current_health
	await _frames(50)
	var spot := _tank.global_position
	_tank.global_position = Vector3(5, 0, 0)
	_check(await _until(drone, &"Reload", 120), "Drops, then reloads")
	_check(is_equal_approx(_tank.health.current_health, before), "Leaving the locked disc dodges it")
	var crates := _crates()
	_check(crates.size() == 1 and (crates[0] as Node3D).global_position.distance_to(spot) < 0.2, "The crate lands on the marked spot and stays")
	if crates.is_empty():
		await _close()
		return
	_check((crates[0] as Node).is_in_group(&"cover") and ((crates[0] as CollisionObject3D).collision_layer & 1) != 0, "It is solid cover")
	_check(not drone.is_loaded and is_equal_approx(drone.health.damage_multiplier, 1.35), "Empty: takes bonus damage")
	await _frames(110)
	_check(drone.state_machine.get_current_state_name() == &"Reload", "A miss makes the reload longer")
	await _frames(60)
	_check(drone.is_loaded and is_equal_approx(drone.health.damage_multiplier, 1.0), "Loaded again, bonus gone")
	(crates[0] as BreakableProp).get_node("Hurtbox3D").receive_hit(_hit(5.0))
	_check((crates[0] as BreakableProp).is_broken, "The player can smash it")
	await _close()


func _test_hit_and_barrel() -> void:
	print("-- crushing the player, barrel load")
	await _open()
	var drone := _add(DROPPER, Vector3(0, 0, -3)) as CrateDropperEnemy
	await _frames(2)
	var before := _tank.health.current_health
	drone.release_load(_tank.global_position)
	await _frames(30)
	_check(is_equal_approx(before - _tank.health.current_health, _tank.damage_taken_from(18.0)), "The crate is a strong hit (%.1f)" % (before - _tank.health.current_health))
	_check(drone.last_drop_hit, "The drone knows it hit")
	_check(_crates().is_empty(), "It breaks on the player instead of trapping them")
	drone.set_physics_process(false)
	drone.take_load()
	drone.take_load()
	_check(drone.carries_barrel and is_equal_approx(drone.get_drop_radius(), 2.8), "Every third load is a barrel with a wider disc")
	await _frames(60)
	_tank.global_position = Vector3(6, 0, 0)
	var victim := _add(COMPACTOR, Vector3(1.5, 0, 6)) as EnemyBase
	await _frames(2)
	var victim_at := victim.global_position
	var victim_hp := victim.health.current_health
	drone.global_position = victim_at + Vector3(1.5, 0, 0)
	var drone_hp := drone.health.current_health
	drone.release_load(victim_at + Vector3(1.0, 0, 0))
	await _frames(30)
	_check(is_equal_approx(drone.health.current_health, drone_hp), "Its own barrel does not hurt the drone")
	_check(victim.health.current_health < victim_hp, "The barrel also hurts enemies")
	_check(_crates().is_empty(), "A barrel leaves no cover")
	drone.take_load()
	drone.carries_barrel = true
	drone.release_load(drone.global_position, _tank)
	await _frames(30)
	_check(drone.health.current_health < drone_hp, "Shaken loose by the player, it does")
	await _close()


func _test_jolt() -> void:
	print("-- jolted loose")
	await _open()
	_tank.global_position = Vector3(0.5, 0, 0)
	var drone := _add(DROPPER, Vector3.ZERO) as CrateDropperEnemy
	var victim := _add(COMPACTOR, Vector3(0, 0, -1.0)) as EnemyBase
	victim.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)
	var before := _tank.health.current_health
	drone.state_machine.transition_to(&"Drop_Telegraph", {}, true)
	drone.hurtbox.receive_hit(_hit(8.0))
	_check(drone.is_loaded and drone.state_machine.get_current_state_name() == &"Drop_Telegraph", "One light hit does not stop the drop")
	drone.hurtbox.receive_hit(_hit(8.0, true))
	_check(not drone.is_loaded and drone.state_machine.get_current_state_name() == &"Hit_React", "A heavy hit shakes the load off")
	await _frames(25)
	_check(is_equal_approx(_tank.health.current_health, before), "A load shaken loose spares the player")
	_check(is_equal_approx(victim.health.current_health, 7.0), "It crushes the enemy below for 28 (%.1f left)" % victim.health.current_health)
	_check(await _until(drone, &"Reload", 60), "Then it has to reload")
	drone.take_load()
	drone.state_machine.transition_to(&"Hover_Move", {}, true)
	for _i in 4:
		drone.hurtbox.receive_hit(_hit(7.0))
	_check(not drone.is_loaded, "Four light hits (28 damage) do it too")
	drone.take_load()
	var falling: Array = []
	drone.load_dropped.connect(func(l: CrateDropperLoad) -> void: falling.append(l))
	drone.hurtbox.receive_hit(_hit(999.0, true))
	_check(drone.state_machine.get_current_state_name() == &"Death" and falling.size() == 1 and falling[0].spares_player, "Killed while loaded, the load falls and spares the player")
	await _close()


func _test_limits() -> void:
	print("-- crate limit, blocked spots, flying over things")
	await _open()
	_tank.global_position = Vector3(0, 0, 25)
	var drone := _add(DROPPER, Vector3(0, 0, -6)) as CrateDropperEnemy
	await _frames(2)
	for i in 6:
		if not drone.is_loaded:
			drone.take_load()
		drone.carries_barrel = false
		drone.release_load(Vector3(-10 + i * 3, 0, -12))
		await _frames(26)
	_check(_crates().size() == 4, "Only four dropped crates stand at once (%d)" % _crates().size())
	_box(Vector3(2, 3, 2), Vector3(12, 1.5, 0))
	drone.take_load()
	drone.carries_barrel = false
	drone.release_load(Vector3(12, 0, 0))
	await _frames(26)
	_check(_crates().size() == 4, "A crate dropped on a wall breaks")
	_add(PIT, Vector3.ZERO)
	_add("res://scenes/environment/floor1/scrap_crate.tscn", Vector3(0, 0, -3.4))
	var over := _add(DROPPER, Vector3(0, 0, -5)) as CrateDropperEnemy
	await _frames(2)
	_tank.global_position = Vector3(0, 0, 4)
	over.sensor.set_target(_tank, true)
	over.state_machine.transition_to(&"Drop_Telegraph", {}, true)
	await _frames(66)
	_check(over.global_position.z > 2.5 and not over.health.is_dead, "It flies over crates and the crusher pit (z=%.1f)" % over.global_position.z)
	await _close()
