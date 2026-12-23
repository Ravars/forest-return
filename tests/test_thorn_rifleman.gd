extends SceneTree
## Headless verification for N10 — The Thorn-Rifleman.

const RIFLEMAN_SCENE := preload("res://scenes/enemies/thorn_rifleman/thorn_rifleman.tscn")
const GOLEM_SCENE := preload("res://scenes/enemies/bark_golem/bark_golem.tscn")
const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")
const TICK := 1.0 / 60.0

var _failed: bool = false
var _arena: Node3D = null
var _player: PlayerTank = null
var _hits: Array[Node3D] = []
var _shots: int = 0


func _assert(cond: bool, msg: String) -> void:
	print(("PASS: %s" if cond else "FAIL: %s") % msg)
	if not cond:
		push_error("ASSERT FAILED: %s" % msg)
		_failed = true


func _step(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _initialize() -> void:
	call_deferred(&"_run_tests")


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	_arena.add_child(body)
	return body


func _spawn(at: Vector3) -> ThornRiflemanEnemy:
	var rifleman: ThornRiflemanEnemy = RIFLEMAN_SCENE.instantiate()
	rifleman.position = at
	_arena.add_child(rifleman)
	rifleman.rail_hit.connect(func(target: Node3D) -> void: _hits.append(target))
	rifleman.rail_fired.connect(func(_d: Vector3, _l: float) -> void: _shots += 1)
	rifleman.sensor.set_target(_player, true)
	rifleman.clear_all_cooldowns()
	return rifleman


## Steps until `state` is entered; returns elapsed game time or -1.
func _wait_state(rifleman: ThornRiflemanEnemy, state: StringName, limit: float) -> float:
	var t := 0.0
	while t < limit:
		if rifleman.state_machine.get_current_state_name() == state:
			return t
		await physics_frame
		t += TICK * Engine.time_scale
	return -1.0


func _reset_player(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.health.initialize(9999.0)
	_hits.clear()
	_shots = 0


func _run_tests() -> void:
	_arena = Node3D.new()
	root.add_child(_arena)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector3(0, 0, 9)
	_arena.add_child(_player)
	await _step(3)
	_reset_player(Vector3(0, 0, 9))

	var rifleman := _spawn(Vector3.ZERO)
	await _step(2)
	for clip in [&"Idle", &"Move_Reposition", &"Aim_LaserTrack", &"Rail_LockFlash", &"Rail_FireRecoil", &"Aim_BreakStagger", &"Hit_React", &"Death"]:
		_assert(rifleman.anim_controller.has_clip(clip), "Has clip %s" % clip)

	# 1. Telegraph timing, and the shot connects with a player who stands still.
	_assert(await _wait_state(rifleman, &"Aim_LaserTrack", 4.0) >= 0.0, "Starts aiming at a player in sight")
	var track_time := await _wait_state(rifleman, &"Rail_LockFlash", 3.0)
	_assert(absf(track_time - 1.26) < 0.08, "Brace + tracking laser lasts about 1.26 s (%.2f)" % track_time)
	var locked := rifleman.movement.get_forward()
	var lock_time := await _wait_state(rifleman, &"Rail_FireRecoil", 2.0)
	_assert(absf(lock_time - 0.30) < 0.05, "Locked beam lasts about 0.3 s (%.2f)" % lock_time)
	await _step(4)
	_assert(_hits.has(_player), "Railshot hits a player who never moved")
	_assert(_hits.count(_player) == 1, "One shot hits once")
	_assert(rifleman.health.damage_multiplier > 1.0, "Vents after the shot (bonus damage window)")
	_assert(rifleman.movement.get_forward().dot(locked) > 0.999, "Direction stays frozen from lock to shot")

	# 2. Stepping aside during the lock is enough.
	_reset_player(Vector3(0, 0, 9))
	await _wait_state(rifleman, &"Idle", 3.0)
	rifleman.clear_all_cooldowns()
	_assert(await _wait_state(rifleman, &"Rail_LockFlash", 6.0) >= 0.0, "Aims again")
	_hits.clear()
	_player.global_position += rifleman.movement.get_forward().cross(Vector3.UP) * 1.3
	await _wait_state(rifleman, &"Rail_FireRecoil", 2.0)
	await _step(5)
	_assert(_hits.is_empty(), "A 1.3 m sidestep during the lock dodges the shot")

	# 3. Walls stop the shot.
	rifleman.queue_free()
	await _step(2)
	_reset_player(Vector3(0, 0, 9))
	rifleman = _spawn(Vector3.ZERO)
	_assert(await _wait_state(rifleman, &"Rail_LockFlash", 6.0) >= 0.0, "Locks on")
	var wall := _box(Vector3(6, 4, 0.5), Vector3(0, 2, 5))
	await _step(2)
	await _wait_state(rifleman, &"Rail_FireRecoil", 2.0)
	await _step(5)
	_assert(_hits.is_empty() and _shots == 1, "A wall between them stops the shot")

	# 4. With the sightline cut it walks (never dashes) until it sees the player again.
	rifleman.clear_all_cooldowns()
	var walked := await _wait_state(rifleman, &"Move_Reposition", 5.0)
	_assert(walked >= 0.0, "Repositions when a wall blocks the view")
	var top_speed := 0.0
	var found_view := false
	for _i in range(420):
		await physics_frame
		top_speed = maxf(top_speed, Vector2(rifleman.velocity.x, rifleman.velocity.z).length())
		if rifleman.ai.has_sightline_from(rifleman.global_position):
			found_view = true
	_assert(found_view, "Finds a new sightline around the wall")
	_assert(top_speed <= rifleman.stats.move_speed + 0.3, "Moves at walking speed only (max %.2f m/s)" % top_speed)
	wall.queue_free()
	rifleman.queue_free()
	await _step(2)

	# 5. Friendly fire: the shot pierces a Bark-Golem's shield and still reaches the player.
	_reset_player(Vector3(0, 0, 9))
	rifleman = _spawn(Vector3.ZERO)
	_assert(await _wait_state(rifleman, &"Rail_LockFlash", 6.0) >= 0.0, "Locks on")
	var golem: BarkGolemEnemy = GOLEM_SCENE.instantiate()
	golem.position = rifleman.movement.get_forward() * 4.0
	_arena.add_child(golem)
	golem.rotation.y = rifleman.rotation.y + PI
	await _step(1)
	await _wait_state(rifleman, &"Rail_FireRecoil", 2.0)
	await _step(4)
	_assert(_hits.has(golem) and golem.health.current_health < golem.stats.max_health, "Baited shot damages a Bark-Golem in the way")
	_assert(golem.state_machine.get_current_state_name() in [&"ShieldBreak_Stagger", &"Stagger_ExposedLoop"], "Baited shot breaks the Bark-Golem's shield")
	_assert(_hits.has(_player), "Shot pierces through to the player")
	golem.queue_free()
	rifleman.queue_free()
	await _step(2)

	# 6. Chip damage does not cancel the aim, a real impact does.
	_reset_player(Vector3(0, 0, 9))
	rifleman = _spawn(Vector3.ZERO)
	await _wait_state(rifleman, &"Aim_LaserTrack", 4.0)
	await _step(10)
	rifleman.hurtbox.receive_hit(HitData.create(2.0, HitData.HitStrength.LIGHT, 0.0, Vector3.BACK, _player, 4.0))
	_assert(rifleman.state_machine.get_current_state_name() == &"Aim_LaserTrack", "Light chip hit does not cancel the aim")
	rifleman.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.MID, 2.0, Vector3.BACK, _player, 18.0))
	_assert(rifleman.state_machine.get_current_state_name() == &"Aim_BreakStagger", "A solid swing knocks the shot out")
	_assert(not rifleman.sight.visible, "Laser switches off when the aim breaks")
	await _wait_state(rifleman, &"Idle", 3.0)
	_assert(_shots == 0, "No shot after a broken aim")
	_assert(is_equal_approx(rifleman.health.damage_multiplier, 1.0), "Bonus damage ends with the stagger")

	# 7. Death.
	rifleman.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, _player))
	await _step(3)
	_assert(rifleman.health.is_dead and rifleman.state_machine.get_current_state_name() == &"Death", "Dies into Death state")
	await _step(80)

	_arena.queue_free()
	await process_frame
	print("THORN RIFLEMAN TEST FAILED" if _failed else "ALL THORN RIFLEMAN TESTS PASSED")
	quit(1 if _failed else 0)
