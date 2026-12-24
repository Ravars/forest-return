extends SceneTree
## 15 The Prism-Scarab: shell, flip, the spinning cross and turning it on its friends. Run with --fixed-fps 60.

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


func _open(player_at: Vector3) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_wall(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_tank.position = player_at
	_stage.add_child(_tank)
	await _frames(4)


func _close() -> void:
	_stage.queue_free()
	await _frames(3)


func _wall(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = at
	_stage.add_child(body)


func _add(id: String, at: Vector3, aggro: bool = true) -> EnemyBase:
	var node := (load("res://scenes/enemies/%s/%s.tscn" % [id, id]) as PackedScene).instantiate() as EnemyBase
	node.position = at
	_stage.add_child(node)
	await _frames(2)
	if aggro:
		node.sensor.set_target(_tank, true)
	return node


## A target that stands still and does nothing.
func _dummy(at: Vector3) -> EnemyBase:
	var node := await _add("compactor", at, false)
	node.health.max_health = 200.0
	node.health.current_health = 200.0
	node.set_physics_process(false)
	return node


func _until(enemy: EnemyBase, state: StringName, limit: int = 600) -> bool:
	for _i in limit:
		if enemy.state_machine.get_current_state_name() == state:
			return true
		await physics_frame
	return false


func _hit(enemy: EnemyBase, damage: float, heavy: bool = false, poise: float = -1.0) -> void:
	var hit := HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, _tank)
	if poise >= 0.0:
		hit.poise_damage = poise
	enemy.hurtbox.receive_hit(hit)


func _done() -> void:
	print("RESULT: ", "ALL PASS" if _failures == 0 else "%d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_common(id: String, clips: Array[StringName]) -> void:
	print("-- setup")
	await _open(Vector3(0, 0, 12))
	var enemy := await _add(id, Vector3.ZERO, false)
	for clip in clips:
		_check(enemy.anim_controller.has_clip(clip), "Clip %s" % clip)
	_check(enemy.audio_controller._archetype_key == id, "Has its own sounds")
	for path: String in enemy.audio_controller._state_map.values():
		_check(ResourceLoader.exists(path.trim_prefix("loop:")), "Sound %s" % path.get_file())
	var pool := load("res://resources/rooms/floor3_room_pool.tres") as FloorRoomPool
	_check(pool.enemy_pool.any(func(s: PackedScene) -> bool: return s.resource_path.contains(id)), "In the Floor 3 pool")
	_hit(enemy, 9999.0, true)
	_check(await _until(enemy, &"Death", 20), "Dies")
	await _frames(100)
	await _close()



func _run() -> void:
	await _test_common("prism_scarab", [&"Idle", &"Move_March", &"Reflect_BraceDeflect", &"PrismOpen_Windup", &"PrismBurst_SpinFire", &"PrismClose_Snap", &"Hit_React", &"Stagger_FlipExposed", &"Exposed_Loop", &"Death"])
	await _test_shell()
	await _test_cross()
	await _test_turned()
	_done()


func _test_shell() -> void:
	print("-- shell")
	await _open(Vector3(0, 0, 26))
	var scarab := await _add("prism_scarab", Vector3.ZERO) as PrismScarabEnemy
	var full := scarab.health.current_health
	await _frames(20)
	_check(scarab.global_position.z > 0.3, "Marches at the player")
	_hit(scarab, 10.0, false, 10.0)
	var light := full - scarab.health.current_health
	_check(light < 4.0, "The shell takes most of a light hit (%.1f of 10)" % light)
	_check(scarab.state_machine.get_current_state_name() == &"Shell_Brace" and scarab.is_turned, "Braces, and holds the player's light")
	await _frames(180)
	_check(not scarab.is_turned, "Which fades")
	_hit(scarab, 10.0, true, 40.0)
	_hit(scarab, 10.0, true, 40.0)
	await _frames(2)
	_check(scarab.is_exposed(), "Two heavy hits flip it open")
	full = scarab.health.current_health
	_hit(scarab, 10.0)
	_check(full - scarab.health.current_health > 14.0, "Soft inside (%.0f of 10)" % (full - scarab.health.current_health))
	_check(await _until(scarab, &"Move_March", 300), "Closes and marches on")
	await _close()


func _test_cross() -> void:
	print("-- cross")
	await _open(Vector3(0, 0, 3.5))
	var scarab := await _add("prism_scarab", Vector3.ZERO) as PrismScarabEnemy
	var full := _tank.health.current_health
	_check(await _until(scarab, &"Prism_Open"), "Opens near the player")
	await _frames(20)
	_check(scarab.vfx.painter.visible and is_equal_approx(_tank.health.current_health, full), "Draws the cross first")
	_check(not scarab.get_cross().any(func(a: GlassLight.Stretch) -> bool: return a.is_near(_tank.global_position, 0.5)), "Never opens on top of the player")
	_check(await _until(scarab, &"Prism_Burst"), "Turns it")
	var friend := await _dummy(Vector3(3, 0, 0))
	var yaw := scarab.cross_yaw
	await _frames(30)
	_check(absf(angle_difference(yaw, scarab.cross_yaw)) > 0.3, "It spins")
	_check(await _until(scarab, &"Prism_Close", 300), "And ends")
	_check(_tank.health.current_health < full, "Standing still is punished (%.0f)" % (full - _tank.health.current_health))
	_check(is_equal_approx(friend.health.current_health, 200.0), "Its own light leaves friends alone")
	_check(not scarab.vfx.painter.visible and not scarab.is_open, "Shut again")
	full = _tank.health.current_health
	_tank.global_position = Vector3(0, 0, 7)
	scarab.state_machine.transition_to(&"Prism_Open", {}, true)
	await _until(scarab, &"Prism_Close", 400)
	_check(is_equal_approx(_tank.health.current_health, full), "Out of reach is safe")
	await _close()


func _test_turned() -> void:
	print("-- turned")
	await _open(Vector3(0, 0, 3.5))
	var scarab := await _add("prism_scarab", Vector3.ZERO) as PrismScarabEnemy
	var friend := await _dummy(Vector3(3, 0, 0))
	await _until(scarab, &"Prism_Burst")
	var side := scarab.spin_side
	_hit(scarab, 4.0)
	_check(not scarab.is_turned, "One light hit is not enough")
	_hit(scarab, 4.0)
	_check(scarab.is_turned and scarab.spin_side == -side, "Two turn it and send it back")
	var full := _tank.health.current_health
	await _until(scarab, &"Prism_Close", 400)
	_check(is_equal_approx(_tank.health.current_health, full), "Gold light spares the player")
	_check(friend.health.current_health < 200.0, "And burns its friends (%.0f)" % (200.0 - friend.health.current_health))
	_check(scarab.health.current_health > 0.0 and not scarab.is_turned, "Hostile again once shut")
	await _close()
