extends SceneTree
## Headless verification for N11 — The Aegis-Canister.

const AEGIS_SCENE := preload("res://scenes/enemies/aegis_canister/aegis_canister.tscn")
const RIFLEMAN_SCENE := preload("res://scenes/enemies/thorn_rifleman/thorn_rifleman.tscn")
const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")

var _failed: bool = false
var _arena: Node3D = null
var _player: PlayerTank = null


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


func _spawn_aegis(at: Vector3) -> AegisCanisterEnemy:
	var aegis: AegisCanisterEnemy = AEGIS_SCENE.instantiate()
	aegis.position = at
	aegis.rotation.y = PI # faces +Z, where the player stands
	_arena.add_child(aegis)
	aegis.sensor.set_target(_player, true)
	aegis.pulse_cooldown_remaining = 999.0
	return aegis


## A real player swing: an active hitbox of the player's layer placed over the targets.
func _swing(at: Vector3, size: Vector3, strength: HitData.HitStrength, poise: float) -> void:
	var hitbox := Hitbox3D.new()
	hitbox.owner_entity = _player
	hitbox.collision_layer = 8
	hitbox.collision_mask = 64
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	hitbox.add_child(shape)
	_arena.add_child(hitbox)
	hitbox.global_position = at
	hitbox.activate(HitData.create(10.0, strength, 0.0, Vector3.ZERO, _player, poise))
	await _step(4)
	hitbox.queue_free()


func _wait_state(enemy: EnemyBase, state: StringName, frames: int) -> bool:
	for _i in range(frames):
		if enemy.state_machine.get_current_state_name() == state:
			return true
		await physics_frame
	return false


func _run_tests() -> void:
	_arena = Node3D.new()
	root.add_child(_arena)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60, 1, 60)
	floor_shape.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)
	_arena.add_child(floor_body)
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector3(0, 0, 3.0)
	_arena.add_child(_player)
	await _step(3)
	_player.health.initialize(9999.0)

	var aegis := _spawn_aegis(Vector3.ZERO)
	var ally: ThornRiflemanEnemy = RIFLEMAN_SCENE.instantiate()
	ally.position = Vector3(0, 0, -1.6)
	_arena.add_child(ally)
	ally.set_physics_process(false)
	ally.set_process(false)
	await _step(24)
	for clip in [&"Idle", &"Move_GuardRoll", &"Shield_BlockFlare", &"Shield_Pulse", &"Shield_BreakStagger", &"Hit_React", &"Death"]:
		_assert(aegis.anim_controller.has_clip(clip), "Has clip %s" % clip)
	_assert(aegis.barrier.is_up, "Wall is up from the start")
	_assert(aegis.ai.find_ward() == ally, "Chooses the Thorn-Rifleman as its ward")

	# 1. Light swings from the front: wall, cart and ally behind it all stay unharmed.
	var player_health := _player.health.current_health
	var blocked := [0]
	aegis.barrier_blocked.connect(func(_h: HitData) -> void: blocked[0] += 1)
	await _swing(Vector3(0, 1, 0), Vector3(3, 1.5, 6), HitData.HitStrength.MID, 18.0)
	_assert(is_equal_approx(aegis.health.current_health, aegis.stats.max_health), "Frontal light swing does not hurt the cart")
	_assert(is_equal_approx(ally.health.current_health, ally.stats.max_health), "Ally behind the wall is protected")
	_assert(blocked[0] == 1, "One swing counts as one block (%d)" % blocked[0])
	_assert(_player.health.current_health < player_health, "Block sparks back at the attacker")
	_assert(aegis.barrier.is_up and is_zero_approx(aegis.guard_damage), "Light hits never wear the wall down")

	# 2. The same swing from behind reaches both.
	await _step(30)
	_player.global_position = aegis.to_global(Vector3(0, 0, 4.5))
	await _step(2)
	await _swing(aegis.to_global(Vector3(0, 1, 1.2)), Vector3(3, 1.5, 3.6), HitData.HitStrength.MID, 18.0)
	_assert(aegis.health.current_health < aegis.stats.max_health, "Flank hit damages the cart")
	_assert(ally.health.current_health < ally.stats.max_health, "Ally can be hit from its own side of the wall")

	# 3. The wall is solid for the player, not for allies.
	_player.global_position = aegis.to_global(Vector3(0, 0, -3.2))
	_player.velocity = Vector3.ZERO
	await _step(2)
	var push := (aegis.global_position - _player.global_position).normalized()
	_assert(_player.test_move(_player.global_transform, push * 2.4), "Player cannot walk through the wall")
	_assert(not ally.test_move(Transform3D(ally.global_basis, aegis.to_global(Vector3(2.4, 0.05, -1.3))), aegis.global_basis.x * -1.2), "Allies pass through the wall")

	# 4. Its turn is slow enough to be circled.
	var turned := 0.0
	var last := aegis.rotation.y
	_player.global_position = aegis.to_global(Vector3(3.5, 0, 0.5))
	for _i in range(60):
		await physics_frame
		turned += absf(angle_difference(last, aegis.rotation.y))
		last = aegis.rotation.y
	_assert(turned <= aegis.guard_data.guard_turn_rate * 1.05 and turned > 0.3, "Turns slowly towards the player (%.2f rad in 1 s)" % turned)

	# 5. Heavy hits shatter the wall; it staggers, then reboots.
	_player.global_position = aegis.to_global(Vector3(0, 0, -3.0))
	await _step(2)
	await _swing(aegis.to_global(Vector3(0, 1, -1.4)), Vector3(2, 1.5, 0.8), HitData.HitStrength.HEAVY, 40.0)
	_assert(aegis.barrier.is_up and aegis.guard_damage > 0.0, "One finisher (40 poise) cracks the wall")
	await _step(12)
	await _swing(aegis.to_global(Vector3(0, 1, -1.4)), Vector3(2, 1.5, 0.8), HitData.HitStrength.HEAVY, 40.0)
	_assert(not aegis.barrier.is_up, "The second one shatters it")
	_assert(aegis.state_machine.get_current_state_name() == &"Shield_BreakStagger", "Guard-break stagger")
	var before := aegis.health.current_health
	_player.global_position = aegis.to_global(Vector3(0, 0, -3.0))
	await _step(2)
	await _swing(aegis.to_global(Vector3(0, 1, -0.4)), Vector3(2, 1.5, 1.6), HitData.HitStrength.MID, 10.0)
	_assert(before - aegis.health.current_health > 10.5, "Exposed cart takes bonus damage from the front")
	_assert(await _wait_state(aegis, &"Idle", 200), "Recovers from the stagger")
	_assert(aegis.barrier.is_up and is_zero_approx(aegis.guard_damage), "Wall is whole again after the reboot")

	# 6. Pulse shoves a player leaning on the wall, and stepping out of the lane avoids it.
	ally.queue_free()
	aegis.queue_free()
	await _step(2)
	for dodge: bool in [false, true]:
		_player.global_position = Vector3(0, 0, 2.6)
		_player.velocity = Vector3.ZERO
		aegis = _spawn_aegis(Vector3.ZERO)
		await _step(3)
		aegis.clear_all_cooldowns()
		_assert(await _wait_state(aegis, &"Shield_Pulse", 60), "Starts a pulse against a player in front")
		player_health = _player.health.current_health
		if dodge:
			_player.global_position = Vector3(3.2, 0, 2.6)
		await _step(52)
		if dodge:
			_assert(is_equal_approx(_player.health.current_health, player_health), "Leaving the lane avoids the shove")
		else:
			_assert(_player.health.current_health < player_health, "Pulse hits a player in the lane")
			_assert(_player.global_position.z > 3.0, "Pulse shoves the player away (z %.2f)" % _player.global_position.z)
		aegis.queue_free()
		await _step(2)

	# 7. Escort: rolls between its ward and the player, never faster than its crawl.
	_player.global_position = Vector3(0, 0, 9)
	aegis = _spawn_aegis(Vector3(5, 0, 0))
	ally = RIFLEMAN_SCENE.instantiate()
	ally.position = Vector3(0, 0, -3)
	_arena.add_child(ally)
	ally.set_physics_process(false)
	ally.set_process(false)
	var top_speed := 0.0
	for _i in range(260):
		await physics_frame
		top_speed = maxf(top_speed, Vector2(aegis.velocity.x, aegis.velocity.z).length())
	_assert(absf(aegis.global_position.x) < 1.2 and aegis.global_position.z > -2.0 and aegis.global_position.z < 1.5, "Stands between ward and player (%s)" % aegis.global_position)
	_assert(aegis.barrier.covers(_player.global_position, ally.global_position), "Wall covers the ward from the player")
	_assert(top_speed <= aegis.stats.move_speed + 0.2, "Never faster than its crawl (max %.2f m/s)" % top_speed)

	# 8. Death drops the wall.
	aegis.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, _player))
	await _step(3)
	_assert(aegis.state_machine.get_current_state_name() == &"Death" and not aegis.barrier.is_up, "Death drops the wall")
	await _step(80)
	_assert(not aegis.barrier.is_up, "Wall stays down after death")

	_arena.queue_free()
	await process_frame
	print("AEGIS CANISTER TEST FAILED" if _failed else "ALL AEGIS CANISTER TESTS PASSED")
	quit(1 if _failed else 0)
