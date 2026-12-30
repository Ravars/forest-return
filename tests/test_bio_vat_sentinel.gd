extends SceneTree
## 14 The Bio-Vat Sentinel: the drawn swing, cover, friendly fire, the split beam and the flood. Run with --fixed-fps 60.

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
	await _test_common("bio_vat_sentinel", [&"Idle", &"Aim_TrackTurret", &"Tripod_Walk", &"Laser_Charge_L", &"Laser_Charge_R", &"Laser_Sweep_L", &"Laser_Sweep_R", &"Laser_Cooldown", &"TankBreak_ShortCircuit", &"Stunned_Loop", &"Reboot", &"Hit_React", &"Death"])
	await _test_sweep()
	await _test_cover()
	await _test_friends_and_prism()
	await _test_vat()
	_done()


func _test_sweep() -> void:
	print("-- sweep")
	await _open(Vector3(0, 0, 6))
	var sentinel := await _add("bio_vat_sentinel", Vector3.ZERO) as BioVatSentinelEnemy
	var full := _tank.health.current_health
	_check(await _until(sentinel, &"Laser_Charge"), "Charges when it sees the player")
	await _frames(40)
	_check(sentinel.vfx.fan.visible and sentinel.vfx.painter.visible, "The fan and the aiming line are drawn")
	_check(is_equal_approx(_tank.health.current_health, full), "No damage while charging")
	_check(await _until(sentinel, &"Laser_Sweep"), "Sweeps")
	# The turret must point where the beam is.
	var eye := sentinel.model_root.find_child("Vat_Eye", true, false) as MeshInstance3D
	_check(eye != null and sentinel.trace_beam(sentinel.get_sweep_yaw(0.0)).size() == 1, "One straight beam")
	_check(await _until(sentinel, &"Laser_Cooldown", 200), "Vents afterwards")
	var lost := full - _tank.health.current_health
	_check(is_equal_approx(lost, _tank.damage_taken_from(sentinel.sentinel_data.beam_damage)), "Standing still costs one hit (%.0f)" % lost)
	_check(sentinel.health.damage_multiplier > 1.0 and not sentinel.vfx.fan.visible, "Open while venting, warnings gone")
	_check(sentinel.get_sweep_yaw(0.0) * sentinel.sweep_side > 0.0 and sentinel.get_sweep_yaw(1.0) * sentinel.sweep_side < 0.0, "Swings from one side to the other")
	_check(await _until(sentinel, &"Laser_Charge"), "Charges again")
	_hit(sentinel, 4.0)
	await _frames(1)
	_check(sentinel.state_machine.get_current_state_name() == &"Laser_Charge", "A light hit does not stop it")
	_hit(sentinel, 4.0, true)
	await _frames(2)
	_check(sentinel.state_machine.get_current_state_name() == &"Hit_React" and not sentinel.vfx.fan.visible, "A heavy hit does")
	await _close()


func _test_cover() -> void:
	print("-- cover")
	await _open(Vector3(0, 0, 7))
	_wall(Vector3(9, 3, 1), Vector3(0, 1.5, 4.0))
	var sentinel := await _add("bio_vat_sentinel", Vector3.ZERO) as BioVatSentinelEnemy
	_check(not sentinel.can_see_target() and not sentinel.can_charge(), "Does not fire at what it cannot see")
	var beam := sentinel.trace_beam(0.0)
	sentinel.rotation.y = PI
	beam = sentinel.trace_beam(0.0)
	_check(beam[0].length < 3.6, "The wall stops the beam (%.1f m)" % beam[0].length)
	sentinel.global_position.z = 2.7
	await _frames(2)
	_check(sentinel.trace_beam(0.0)[0].length < 1.0, "Even pressed right against it")
	sentinel.global_position.z = 0.0
	await _frames(2)
	var full := _tank.health.current_health
	sentinel.state_machine.transition_to(&"Laser_Sweep", {}, true)
	await _until(sentinel, &"Laser_Cooldown", 200)
	_check(is_equal_approx(_tank.health.current_health, full), "Cover protects the player")
	_check(await _until(sentinel, &"Tripod_Walk", 400), "Walks to find a line")
	await _close()


func _test_friends_and_prism() -> void:
	print("-- friends and prism")
	await _open(Vector3(0, 0, 20))
	var sentinel := await _add("bio_vat_sentinel", Vector3.ZERO, false) as BioVatSentinelEnemy
	sentinel.rotation.y = PI
	var friend := await _dummy(Vector3(0, 0, 4))
	sentinel.state_machine.transition_to(&"Laser_Sweep", {}, true)
	await _until(sentinel, &"Laser_Cooldown", 200)
	_check(friend.health.current_health < 200.0, "Cuts its own friends (%.0f)" % (200.0 - friend.health.current_health))
	friend.queue_free()
	var scarab := await _add("prism_scarab", Vector3(0, 0, 4), false) as PrismScarabEnemy
	var beam := sentinel.trace_beam(0.0)
	_check(beam.size() == 4 and beam[0].splitter == scarab, "A scarab splits the beam in three")
	_check(not beam[1].is_players and beam[1].get_end().distance_to(beam[3].get_end()) > 4.0, "The pieces spread and are hostile")
	var scarab_health := scarab.health.current_health
	var side := beam[1].from + beam[1].direction * 4.0
	var victim := await _dummy(Vector3(side.x, 0, side.z))
	_hit(scarab, 5.0)
	beam = sentinel.trace_beam(0.0)
	_check(scarab.is_turned and beam[1].is_players and not beam[0].is_players, "After the player hits it the pieces are the player's")
	scarab_health = scarab.health.current_health
	GlassLight.burn(sentinel, beam, 0.38, {}, 15.0, 10.0, 26.0, 1.0)
	_check(is_equal_approx(200.0 - victim.health.current_health, 26.0), "They hurt enemies harder (%.0f)" % (200.0 - victim.health.current_health))
	_check(is_equal_approx(scarab.health.current_health, scarab_health), "The scarab itself is spared")
	_tank.global_position = Vector3(side.x, 0, side.z)
	victim.global_position = Vector3(-20, 0, 0)
	var full := _tank.health.current_health
	GlassLight.burn(sentinel, beam, 0.38, {}, 15.0, 10.0, 26.0, 1.0)
	_check(is_equal_approx(_tank.health.current_health, full), "And spare the player")
	scarab.is_turned = false
	GlassLight.burn(sentinel, sentinel.trace_beam(0.0), 0.38, {}, 15.0, 10.0, 26.0, 1.0)
	_check(_tank.health.current_health < full, "Unturned pieces do not")
	await _close()


func _test_vat() -> void:
	print("-- vat")
	await _open(Vector3(0, 0, 9))
	var sentinel := await _add("bio_vat_sentinel", Vector3.ZERO) as BioVatSentinelEnemy
	var near := await _dummy(Vector3(2.4, 0, 0))
	var far := await _dummy(Vector3(9, 0, 0))
	_hit(sentinel, 56.0)
	await _frames(4)
	_check(sentinel.is_broken and sentinel.state_machine.get_current_state_name() == &"Vat_Break", "Half its health breaks the vat")
	var pools := _stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is VatFlood)
	_check(pools.size() == 1 and pools[0].global_position.distance_to(sentinel.global_position) < 0.2, "The water lies under it")
	_check(near.health.current_health < 200.0 and is_equal_approx(far.health.current_health, 200.0), "The flood shocks what is near (%.0f)" % (200.0 - near.health.current_health))
	_check(sentinel.health.damage_multiplier > 1.4, "Stunned and soft")
	_check(await _until(sentinel, &"Aim_Track", 400), "Restarts")
	_check(sentinel.get_rest_scale() > 1.0, "Slower from now on")
	await _frames(200)
	_check(_stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is VatFlood).is_empty(), "The water dries up")
	await _close()
	await _open(Vector3(0, 0, 9))
	sentinel = await _add("bio_vat_sentinel", Vector3.ZERO) as BioVatSentinelEnemy
	sentinel.state_machine.transition_to(&"Laser_Cooldown", {}, true)
	_hit(sentinel, 5.0, true)
	await _frames(2)
	_check(sentinel.is_broken, "One heavy hit while it vents breaks it at once")
	await _close()
