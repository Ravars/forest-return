extends SceneTree
## 13 The Lotus-Tender: healing the pack, the stolen ring, the swipe and the broken column. Run with --fixed-fps 60.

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
	await _test_common("lotus_tender", [&"Idle", &"Move_SpiderWalk", &"Sanctuary_OpenWindup", &"Sanctuary_ChannelLoop", &"Sanctuary_Close", &"SolarPollen_Swipe", &"GlassBreak_Wilt", &"Wilt_Daze", &"Hit_React", &"Death"])
	await _test_heals_pack()
	await _test_player_takes_ring()
	await _test_swipe()
	await _test_glass()
	_done()


func _test_heals_pack() -> void:
	print("-- pack")
	await _open(Vector3(0, 0, 10))
	var friend := await _dummy(Vector3(0, 0, -6))
	friend.health.current_health = 100.0
	var tender := await _add("lotus_tender", Vector3(0, 0, 2)) as LotusTenderEnemy
	_check(await _until(tender, &"Sanctuary_Channel"), "Opens its ring")
	_check(tender._flat_distance(friend) <= tender.get_ring_radius(), "Walked to its friend first (%.1f m)" % tender._flat_distance(friend))
	_check(tender.vfx.is_ring_visible(), "The ring is drawn")
	_tank.health.current_health = 50.0
	_tank.global_position = tender.global_position + Vector3(0, 0, 3.2)
	await _frames(130)
	_check(friend.health.current_health >= 110.0, "Friend mended (%.0f)" % friend.health.current_health)
	_check(is_equal_approx(_tank.health.current_health, 50.0) or _tank.health.current_health < 50.0, "Player gets nothing while the friend holds the ring")
	_check(await _until(tender, &"Sanctuary_Close", 500), "Closes again")
	await _close()


func _test_player_takes_ring() -> void:
	print("-- player's ring")
	await _open(Vector3(0, 0, 3.2))
	_tank.health.current_health = 40.0
	var tender := await _add("lotus_tender", Vector3.ZERO) as LotusTenderEnemy
	tender.tender_data = tender.tender_data.duplicate()
	tender.tender_data.swipe_trigger_range = 0.5
	tender.state_machine.transition_to(&"Sanctuary_Open", {}, true)
	await _until(tender, &"Sanctuary_Channel")
	_tank.global_position = tender.global_position + Vector3(0, 0, 3.0)
	await _frames(5)
	_check(tender.is_ring_players(), "Alone with it, the player holds the ring")
	await _until(tender, &"Sanctuary_Close", 500)
	_check(_tank.health.current_health > 50.0, "Player mended (%.0f)" % _tank.health.current_health)
	for _i in 30:
		tender.pulse()
	_check(_tank.health.current_health <= 40.0 + tender.tender_data.player_heal_total + 0.01, "Never more than its share (%.0f)" % _tank.health.current_health)
	await _close()


func _test_swipe() -> void:
	print("-- swipe")
	await _open(Vector3(0, 0, 2.0))
	var tender := await _add("lotus_tender", Vector3.ZERO) as LotusTenderEnemy
	var before := _tank.health.current_health
	_check(await _until(tender, &"Pollen_Swipe", 200), "Swipes at a close player")
	await _frames(20)
	_check(tender.vfx.fan.visible and is_equal_approx(_tank.health.current_health, before), "Warned first, no damage yet")
	await _frames(30)
	_check(_tank.health.current_health < before, "The swipe lands (%.0f)" % (before - _tank.health.current_health))
	await _until(tender, &"Move_Follow", 200)
	tender.note_swipe()
	_tank.global_position = tender.global_position + Vector3(0, 0, 2.0)
	before = _tank.health.current_health
	tender.state_machine.transition_to(&"Pollen_Swipe", {}, true)
	await _frames(12)
	_tank.global_position = tender.global_position + Vector3(0, 0, 5.0)
	await _frames(50)
	_check(is_equal_approx(_tank.health.current_health, before), "Stepping back avoids it")
	await _close()


func _test_glass() -> void:
	print("-- glass")
	await _open(Vector3(0, 0, 8))
	var tender := await _add("lotus_tender", Vector3.ZERO) as LotusTenderEnemy
	var full := tender.get_ring_radius()
	tender.state_machine.transition_to(&"Sanctuary_Channel", {}, true)
	_hit(tender, 4.0)
	await _frames(2)
	_check(tender.state_machine.get_current_state_name() == &"Sanctuary_Channel", "A light hit does not stop the channel")
	_hit(tender, 4.0, true)
	await _frames(2)
	_check(tender.is_broken and tender.state_machine.get_current_state_name() == &"Glass_Break", "A heavy hit breaks the column")
	_check(tender.get_ring_radius() < full * 0.6, "Ring is about half")
	_check(tender.health.damage_multiplier > 1.3, "Takes more damage while wilted")
	_check(await _until(tender, &"Move_Follow", 300) and is_equal_approx(tender.health.damage_multiplier, 1.0), "Recovers")
	await _close()
	await _open(Vector3(0, 0, 8))
	tender = await _add("lotus_tender", Vector3.ZERO) as LotusTenderEnemy
	_hit(tender, 42.0)
	await _frames(3)
	_check(tender.is_broken, "Half its health also breaks it")
	await _close()
