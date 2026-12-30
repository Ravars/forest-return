extends SceneTree
## N8 The Thumper-Pylon: beat, slam, rings, shoving allies, jamming, taking turns. Run with --fixed-fps 60.

const PYLON := "res://scenes/enemies/thumper_pylon/thumper_pylon.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const ISOPOD := "res://scenes/enemies/scrap_isopod/scrap_isopod.tscn"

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


func _state(enemy: EnemyBase) -> StringName:
	return enemy.state_machine.get_current_state_name()


func _until(enemy: EnemyBase, state: StringName, limit: int = 400) -> bool:
	for _i in limit:
		if _state(enemy) == state:
			return true
		await physics_frame
	return false


func _hit(damage: float, heavy: bool = false) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, _tank)


func _rings(gold: bool) -> int:
	return get_nodes_in_group(ThumperRing.GROUP).filter(func(n: Node) -> bool: return (n as ThumperRing).is_gold == gold and not n.is_queued_for_deletion()).size()


func _frozen(path: String, at: Vector3) -> EnemyBase:
	# Let a player who was just moved away settle first, or the two bodies push each other apart.
	await _frames(2)
	var enemy := _add(path, at) as EnemyBase
	enemy.sensor.target_group = &"nobody"
	return enemy


func _run() -> void:
	await _test_beat()
	await _test_damage()
	await _test_allies()
	await _test_jam()
	await _test_turns()
	print("THUMPER-PYLON: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_beat() -> void:
	print("-- walks up, plants, keeps its beat")
	await _open()
	var pylon := _add(PYLON, Vector3(0, 0, -9)) as ThumperPylonEnemy
	await _frames(2)
	for clip: StringName in [&"Idle", &"Move_Stomp", &"Slam_HoistWindup", &"Slam_ImpactRing", &"Slam_Retract", &"Jam_Enter", &"Jam_Loop", &"Jam_Free", &"Hit_React", &"Death"]:
		_check(pylon.anim_controller.has_clip(clip), "Has clip %s" % clip)
	_check(await _until(pylon, &"Move_Stomp", 60), "Walks towards the player")
	_check(await _until(pylon, &"Slam_HoistWindup", 300), "Plants itself and hoists")
	var spot := pylon.global_position
	var beats: Array[int] = [Engine.get_physics_frames()]
	pylon.state_machine.state_changed.connect(func(_f: StringName, to: StringName) -> void:
		if to == &"Slam_HoistWindup":
			beats.append(Engine.get_physics_frames()))
	for _i in 420:
		await physics_frame
		if pylon.is_pounding():
			_tank.global_position = Vector3(0, 0, 2)
	_check(beats.size() >= 3, "Pounds again and again (%d)" % beats.size())
	var even := true
	for i in range(2, beats.size()):
		even = even and absi((beats[i] - beats[i - 1]) - (beats[1] - beats[0])) <= 1
	_check(even and absi(beats[1] - beats[0] - 136) <= 3, "The beat never changes (%d frames)" % (beats[1] - beats[0]))
	_check(pylon.global_position.distance_to(spot) < 0.1, "It stays planted")
	await _close()


func _test_damage() -> void:
	print("-- weight and rings")
	await _open()
	_tank.global_position = Vector3(0, 0, 1.8)
	var pylon := (await _frozen(PYLON, Vector3.ZERO)) as ThumperPylonEnemy
	await _frames(2)
	var before := _tank.health.current_health
	pylon.slam()
	await _frames(100)
	_check(is_equal_approx(before - _tank.health.current_health, _tank.damage_taken_from(20.0)), "Under the weight: a strong hit, and no ring on top (%.1f)" % (before - _tank.health.current_health))
	_tank.global_position = Vector3(0, 0, 5)
	before = _tank.health.current_health
	pylon.slam()
	_check(is_equal_approx(_tank.health.current_health, before), "Further out the weight itself does nothing")
	await _frames(100)
	_check(is_equal_approx(before - _tank.health.current_health, _tank.damage_taken_from(12.0)), "The rings of one slam hurt once (%.1f)" % (before - _tank.health.current_health))
	_tank.global_position = Vector3(0, 0, 5)
	before = _tank.health.current_health
	_tank.hurtbox.invulnerable = true
	pylon.slam()
	await _frames(100)
	_tank.hurtbox.invulnerable = false
	_check(is_equal_approx(_tank.health.current_health, before), "Dashing through is a clean dodge")
	_tank.global_position = Vector3(0, 0, 9)
	pylon.slam()
	await _frames(100)
	_check(is_equal_approx(_tank.health.current_health, before) and _rings(false) == 0, "Beyond 7.5 m the rings are gone")
	await _close()


func _test_allies() -> void:
	print("-- rings shove other enemies")
	await _open()
	_tank.global_position = Vector3(0, 0, 12)
	var pylon := (await _frozen(PYLON, Vector3.ZERO)) as ThumperPylonEnemy
	var compactor := await _frozen(COMPACTOR, Vector3(4, 0, 0))
	await _frames(20)
	pylon.slam()
	var top := 0.0
	for _i in 60:
		await physics_frame
		top = maxf(top, compactor.global_position.y)
	_check(top > 0.6, "A Compactor is tossed into the air (%.2f m)" % top)
	_check(compactor.health.current_health >= 30.0, "It costs it little (%.1f left)" % compactor.health.current_health)
	compactor.queue_free()
	var ball := _add(ISOPOD, Vector3(-4, 0, 0)) as ScrapIsopodEnemy
	await _frames(3)
	ball.sensor.set_target(_tank, true)
	ball.reset_roll_session(Vector3.RIGHT)
	ball.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	ball.global_position = Vector3(-6, 0, 0)
	pylon.slam()
	var turned := false
	for _i in 60:
		await physics_frame
		turned = turned or _state(ball) == &"Roll_WallBounce"
	var wanted := (_tank.global_position - ball.global_position).normalized()
	_check(turned and ball.active_roll_direction.dot(wanted) > 0.9 and ball.current_bounce_count == 0, "A rolling Isopod shows its new route and turns on the player")
	ball.reset_roll_session(Vector3.RIGHT)
	ball.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	ball.global_position = Vector3(-6, 0, 0)
	ThumperRing.launch_gold(pylon, pylon.global_position, _tank)
	var batted := false
	for _i in 60:
		await physics_frame
		batted = batted or ball.is_batted
	_check(batted, "A gold ring bats it away instead")
	await _close()


func _test_jam() -> void:
	print("-- jamming the weight")
	await _open()
	_tank.global_position = Vector3(0, 0, 3)
	await _frames(2)
	var pylon := _add(PYLON, Vector3.ZERO) as ThumperPylonEnemy
	var compactor := await _frozen(COMPACTOR, Vector3(3.5, 0, 0))
	_check(await _until(pylon, &"Slam_HoistWindup"), "Hoists")
	var before := _tank.health.current_health
	pylon.hurtbox.receive_hit(_hit(12.0))
	_check(_state(pylon) == &"Slam_HoistWindup", "One light hit does not stop it")
	pylon.hurtbox.receive_hit(_hit(1.0, true))
	_check(_state(pylon) == &"Jammed" and is_equal_approx(pylon.health.damage_multiplier, 1.5), "A heavy hit jams it: 50% more damage")
	_check(_rings(true) == 1 and _rings(false) == 0, "One gold ring leaves")
	await _frames(60)
	_check(is_equal_approx(_tank.health.current_health, before), "It spares the player")
	_check(compactor.health.current_health <= 15.1, "It hurts enemies for 20 (%.1f left)" % compactor.health.current_health)
	await _frames(70)
	_check(_state(pylon) == &"Jammed", "Stuck for over two seconds")
	await _frames(20)
	_check(_state(pylon) != &"Jammed" and is_equal_approx(pylon.health.damage_multiplier, 1.0), "Then it is free again, bonus gone")
	_check(await _until(pylon, &"Slam_HoistWindup"), "And back on the beat")
	for _i in 3:
		pylon.hurtbox.receive_hit(_hit(9.0))
	_check(_state(pylon) == &"Jammed", "Three light hits (27 damage) jam it too")
	pylon.state_machine.transition_to(&"Slam_ImpactRing", {}, true)
	pylon.hurtbox.receive_hit(_hit(1.0, true))
	await physics_frame
	_check(_state(pylon) == &"Jammed" and _rings(false) == 0, "A heavy hit as it lands takes the rings back")
	pylon.state_machine.transition_to(&"Slam_HoistWindup", {}, true)
	await _frames(70)
	var gold := _rings(true)
	pylon.state_machine.transition_to(&"Slam_HoistWindup", {}, true)
	pylon.hurtbox.receive_hit(_hit(999.0, true))
	_check(_state(pylon) == &"Death" and _rings(true) == gold + 1, "Killed mid-hoist, the weight still falls on its friends")
	await _close()


func _test_turns() -> void:
	print("-- two pylons take turns")
	await _open()
	_tank.health.max_health = 9999.0
	_tank.health.current_health = 9999.0
	var beats: Array[int] = []
	for x: float in [-3.0, 3.0]:
		var pylon := _add(PYLON, Vector3(x, 0, -3)) as ThumperPylonEnemy
		pylon.state_machine.state_changed.connect(func(_f: StringName, to: StringName) -> void:
			if to == &"Slam_HoistWindup":
				beats.append(Engine.get_physics_frames()))
	for _i in 500:
		await physics_frame
		_tank.global_position = Vector3(0, 0, 1)
	var gap := 9999
	for i in range(1, beats.size()):
		gap = mini(gap, beats[i] - beats[i - 1])
	_check(beats.size() >= 6 and gap >= 58, "Never two hoists within a second (%d hoists, %d frames)" % [beats.size(), gap])
	await _close()
