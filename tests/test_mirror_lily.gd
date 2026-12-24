extends SceneTree
## N19 The Mirror-Lily: bent rails, turned glass, needles, the glare, cracking and mending.
## Run with --fixed-fps 60. Add `-- a` or `-- b` for one half.

const LILY := "res://scenes/enemies/mirror_lily/mirror_lily.tscn"
const RIFLE := "res://scenes/enemies/thorn_rifleman/thorn_rifleman.tscn"
const AEGIS := "res://scenes/enemies/aegis_canister/aegis_canister.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const CLIPS: Array[StringName] = [&"Idle", &"Drift_Move", &"Mirror_Hold", &"Mirror_Bounce", &"Flash_Windup", &"Flash_Fire", &"Turned_Spin", &"Turned_Hold", &"Crack_Daze", &"Mend", &"Death"]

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


func _open(player_at: Vector3 = Vector3.ZERO) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_tank.position = player_at
	_stage.add_child(_tank)
	await _frames(4)


func _close() -> void:
	_stage.queue_free()
	await _frames(3)


func _box(size: Vector3, at: Vector3, cover: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = at
	if cover:
		body.add_to_group(&"cover")
	_stage.add_child(body)
	return body


func _run() -> void:
	var part := " ".join(OS.get_cmdline_user_args())
	if part != "b":
		await _test_setup()
		await _test_path()
		await _test_bank_shot()
		await _test_turned_rail()
		await _test_shield()
	if part != "a":
		await _test_cracks()
		await _test_needles()
		await _test_glare()
		await _test_position()
		await _test_rose()
	print("RESULT: ", "ALL PASS" if _failures == 0 else "%d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _add(path: String, at: Vector3) -> EnemyBase:
	var node := (load(path) as PackedScene).instantiate() as EnemyBase
	node.position = at
	_stage.add_child(node)
	await _frames(2)
	node.sensor.set_target(_tank, true)
	return node


## A lily that stays where it is put.
func _lily(at: Vector3, facing: Vector3 = Vector3.FORWARD) -> MirrorLilyEnemy:
	var lily := await _add(LILY, at) as MirrorLilyEnemy
	lily.state_machine.transition_to(&"Mirror_Hold", {}, true)
	lily.face(facing)
	return lily


func _state(enemy: EnemyBase) -> StringName:
	return enemy.state_machine.get_current_state_name()


func _until(enemy: EnemyBase, state: StringName, limit: int = 500) -> bool:
	for _i in limit:
		if _state(enemy) == state:
			return true
		await physics_frame
	return false


func _hit(damage: float) -> HitData:
	return HitData.create(damage, HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, _tank)


func _test_setup() -> void:
	print("-- setup")
	await _open(Vector3(0, 0, 5))
	var lily := await _lily(Vector3.ZERO)
	for clip in CLIPS:
		_check(lily.anim_controller.has_clip(clip), "Clip %s" % clip)
	_check(lily.vfx._cracks.size() == 3 and not lily.vfx._cracks[0].visible, "Three crack stages, all hidden at first")
	var pool := load("res://resources/rooms/floor2_room_pool.tres") as FloorRoomPool
	_check(pool.enemy_pool.any(func(s: PackedScene) -> bool: return s.resource_path == LILY), "In the Floor 2 pool")
	_check(pool.encounter_pool.any(func(e: RoomEncounterConfig) -> bool: return e.encounter_name == "Trick Shot"), "Trick Shot is a Floor 2 encounter")
	await _close()


func _test_path() -> void:
	print("-- the path")
	await _open(Vector3(20, 0, 20))
	var lily := await _lily(Vector3.ZERO, Vector3(1, 0, 1).normalized())
	lily.set_physics_process(false)
	var from := Vector3(0, 1.49, 6)
	var legs := MirrorPath.trace(self, from, Vector3.FORWARD, 20.0)
	_check(legs.size() == 2 and absf(legs[0].length - 6.0) < 0.05, "The first stretch ends on the glass")
	_check(legs[1].direction.dot(Vector3.RIGHT) > 0.99, "45 degree glass sends it off at a right angle")
	_check(not legs[1].is_players, "Unturned glass keeps it hostile")
	_box(Vector3(1, 4, 4), Vector3(4.5, 2, 0))
	await _frames(2)
	legs = MirrorPath.trace(self, from, Vector3.FORWARD, 20.0)
	_check(absf(legs[1].length - 4.0) < 0.1, "A wall stops the bounced stretch")
	_check(MirrorPath.trace(self, from + Vector3.RIGHT * 2.0, Vector3.FORWARD, 20.0).size() == 1, "A shot past the edge goes straight on")
	var second := await _lily(Vector3(3, 0, 0), Vector3.LEFT)
	second.set_physics_process(false)
	_check(MirrorPath.trace(self, from, Vector3.FORWARD, 20.0).size() <= MirrorPath.MAX_BOUNCES + 1, "Two mirrors cannot trap a shot for ever")
	await _close()


func _test_bank_shot() -> void:
	print("-- round the corner")
	await _open(Vector3(-4, 0, 3))
	_box(Vector3(1, 4, 7), Vector3(0, 2, 2.5))
	var rifle := await _add(RIFLE, Vector3(4, 0, 3)) as ThornRiflemanEnemy
	var lily := await _lily(Vector3(0, 0, -4), Vector3.BACK)
	_check(lily.ai.is_spot_good(), "It sees both the sniper and the player from there")
	var health: float = _tank.health.current_health
	_check(await _until(rifle, &"Aim_LaserTrack") and rifle.bank == lily, "Without a straight line the sniper aims at the glass")
	_check(await _until(rifle, &"Rail_LockFlash"), "It locks")
	var legs := rifle.trace_rail()
	_check(legs.size() == 2 and legs[1].is_near(_tank.global_position + Vector3.UP * 1.49, 0.5), "The drawn line bends onto the player")
	_check(rifle.sight._bounce_strips.size() >= 2 and rifle.sight._bounce_strips[0].is_visible_in_tree(), "The bent stretch is drawn")
	_check(await _until(rifle, &"Rail_FireRecoil"), "It fires")
	await _frames(4)
	_check(_tank.health.current_health < health, "The bent rail hits the player")
	_check(lily.health.current_health == lily.health.max_health and lily.bounce_count == 1, "The lily is unhurt, with one crack")
	_check(lily.vfx._cracks[0].visible and not lily.vfx._cracks[1].visible, "One crack shows")
	_check(not rifle.sight.is_visible_in_tree(), "The line is gone after the shot")
	await _close()


func _test_turned_rail() -> void:
	print("-- shot with its own rail")
	await _open(Vector3(0, 0, 3))
	var rifle := await _add(RIFLE, Vector3(0, 0, -8)) as ThornRiflemanEnemy
	var lily := await _lily(Vector3(0, 0, 1.4), Vector3.RIGHT)
	_check(await _until(rifle, &"Aim_LaserTrack"), "The sniper aims at the player")
	await _frames(20)
	lily.hurtbox.receive_hit(_hit(5.0))
	_check(_state(lily) == &"Turned" and lily.is_turned, "A hit turns the glass")
	_check(absf(lily.movement.get_forward().dot(Vector3.FORWARD)) > 0.98, "It faces straight away from the player")
	lily.hurtbox.receive_hit(_hit(5.0))
	_check(lily.is_turned, "A second hit keeps it turned")
	var health: float = _tank.health.current_health
	var sniper := rifle.health.current_health
	_check(await _until(rifle, &"Rail_LockFlash"), "The sniper locks all the same")
	_check(rifle.trace_rail()[1].is_players, "The way back is drawn as the player's")
	await _until(rifle, &"Rail_FireRecoil")
	await _frames(4)
	_check(sniper - rifle.health.current_health >= 40.0, "The rail comes back for more than it was worth (%.0f)" % (sniper - rifle.health.current_health))
	_check(_tank.health.current_health == health, "The player behind the glass is safe")
	await _until(lily, &"Drift_Move", 400)
	_check(not lily.is_turned, "The glass is its own again after a while")
	await _close()


func _test_shield() -> void:
	print("-- behind the shield")
	await _open(Vector3(14, 0, 14))
	var aegis := await _add(AEGIS, Vector3(0, 0, -3)) as AegisCanisterEnemy
	await _frames(20)
	aegis.set_physics_process(false)
	aegis.state_machine.set_physics_process(false)
	aegis.rotation.y = 0.0
	var behind := MirrorPath.Leg.new()
	behind.from = Vector3(0, 1.49, 3)
	behind.direction = Vector3.FORWARD
	behind.length = 12.0
	var front := MirrorPath.Leg.new()
	front.from = Vector3(0, 1.49, -9)
	front.direction = Vector3.BACK
	front.length = 12.0
	var full := aegis.health.current_health
	_check(not MirrorPath.strike_enemy(front, aegis, 40.0, 5.0, 0.0) and aegis.health.current_health == full, "From the front the wall stops it")
	_check(MirrorPath.strike_enemy(behind, aegis, 40.0, 5.0, 0.0) and aegis.health.current_health < full, "From behind it lands")
	await _close()


func _test_cracks() -> void:
	print("-- three reflections")
	await _open(Vector3(0, 0, 5))
	var lily := await _lily(Vector3.ZERO)
	lily.register_bounce(lily.get_glass_position(), Vector3.BACK)
	lily.register_bounce(lily.get_glass_position(), Vector3.BACK)
	_check(lily.bounce_count == 1, "Two in the same moment count once")
	for _i in 2:
		await _frames(36)
		lily.register_bounce(lily.get_glass_position(), Vector3.BACK)
	await _frames(2)
	_check(_state(lily) == &"Crack_Daze", "The third breaks the glass")
	_check(lily.get_crossing(Vector3(0, 1.49, 5), Vector3.FORWARD) < 0.0, "Broken glass bounces nothing")
	var before := lily.health.current_health
	lily.hurtbox.receive_hit(_hit(10.0))
	_check(absf(before - lily.health.current_health - 15.0) < 0.1, "Hits count half as much again")
	_check(_state(lily) == &"Crack_Daze", "A hit does not end the opening")
	_check(await _until(lily, &"Mend"), "It mends")
	await _until(lily, &"Drift_Move")
	_check(lily.bounce_count == 0 and not lily.vfx._cracks[0].visible and lily.health.damage_multiplier == 1.0, "New glass, no cracks, no bonus")
	lily.hurtbox.receive_hit(_hit(999.0))
	_check(await _until(lily, &"Death"), "It dies")
	_check(not lily.is_glass_up(), "Dead glass bounces nothing")
	await _frames(80)
	await _close()


func _test_needles() -> void:
	print("-- needles")
	await _open(Vector3(0, 0, 4))
	var lily := await _lily(Vector3(0, 0, 0))
	lily.set_physics_process(false)
	lily.state_machine.set_physics_process(false)
	var fat := await _add(COMPACTOR, Vector3(0, 0, -6))
	fat.set_physics_process(false)
	fat.state_machine.set_physics_process(false)
	var health: float = _tank.health.current_health
	var full := fat.health.current_health
	var data := HitData.create(6.0)
	CyanNeedleProjectile.spawn_needle(_stage, Vector3(0, 0.9, -4), Vector3.BACK, 17.0, 1.6, data, fat)
	await _frames(60)
	_check(_tank.health.current_health == health and lily.bounce_count == 1, "The glass sends a needle back")
	_check(fat.health.current_health == full, "Unturned glass does not hurt a friend with it")
	lily.is_turned = true
	CyanNeedleProjectile.spawn_needle(_stage, Vector3(0, 0.9, -4), Vector3.BACK, 17.0, 1.6, data, fat)
	await _frames(60)
	_check(fat.health.current_health < full, "Turned glass does")
	_check(lily.health.current_health == lily.health.max_health, "The needle spares the lily itself")
	await _close()


func _test_glare() -> void:
	print("-- the glare")
	await _open(Vector3(0, 0, 5))
	var lily := await _lily(Vector3.ZERO, Vector3.BACK)
	var health: float = _tank.health.current_health
	_check(await _until(lily, &"Flash_Windup"), "Alone, it gathers light")
	await _until(lily, &"Flash_Fire")
	await _frames(2)
	_check(_tank.health.current_health < health, "Standing in it hurts")
	await _until(lily, &"Mirror_Hold")
	_check(_state(lily) == &"Mirror_Hold", "After a hit it goes straight on")
	await _until(lily, &"Flash_Windup")
	await _frames(50)
	health = _tank.health.current_health
	_tank.global_position += Vector3(3, 0, 0)
	_check(await _until(lily, &"Crack_Daze"), "A miss blinds it")
	_check(_tank.health.current_health == health, "Stepping aside after the lock is enough")
	await _until(lily, &"Flash_Windup", 900)
	var ally := await _add(COMPACTOR, Vector3.ZERO)
	ally.process_mode = Node.PROCESS_MODE_DISABLED
	var away := (lily.global_position - _tank.global_position).normalized()
	ally.global_position = lily.global_position + away * 4.0 + away.cross(Vector3.UP) * 0.9
	var full := ally.health.current_health
	health = _tank.health.current_health
	lily.hurtbox.receive_hit(_hit(4.0))
	_check(_state(lily) == &"Flash_Windup" and lily.is_turned, "A hit turns the light without stopping it")
	await _until(lily, &"Flash_Fire")
	await _frames(2)
	_check(ally.health.current_health < full, "It burns the friend standing behind")
	_check(_tank.health.current_health == health, "And not the player")
	var other := await _lily(Vector3(3, 0, 0))
	var rifle := await _add(RIFLE, Vector3(0, 0, -9)) as ThornRiflemanEnemy
	_check(not other.ai.should_start_glare() and rifle != null, "With a sniper alive it leaves the shooting to that one")
	await _close()


func _test_position() -> void:
	print("-- finding a corner")
	await _open(Vector3(0, 0, 3))
	var rifle := await _add(RIFLE, Vector3(0, 0, -9)) as ThornRiflemanEnemy
	rifle.process_mode = Node.PROCESS_MODE_DISABLED
	var lily := await _add(LILY, Vector3(0, 0, -4)) as MirrorLilyEnemy
	for _i in 900:
		if _state(lily) == &"Mirror_Hold" and lily.ai.is_spot_good():
			break
		await physics_frame
	_check(lily.ai.is_spot_good(), "It floats to where it can bend the shot")
	await _frames(90)
	var to_player := (_tank.global_position - lily.global_position).normalized()
	var arriving := (lily.global_position - rifle.global_position).normalized()
	_check(lily.reflect(arriving).dot(to_player) > 0.99, "And holds the glass at exactly that angle")
	_check(lily.velocity.length() < 0.1, "Standing still")
	await _close()
	await _open(Vector3(0, 0, 3))
	_box(Vector3(60, 4, 1), Vector3(0, 2, -6))
	rifle = await _add(RIFLE, Vector3(0, 0, -9)) as ThornRiflemanEnemy
	rifle.process_mode = Node.PROCESS_MODE_DISABLED
	lily = await _add(LILY, Vector3(0, 0, -2)) as MirrorLilyEnemy
	_check(await _until(lily, &"Flash_Windup", 900) and lily.ai.is_alone, "Walled off from the sniper it fights alone")
	await _close()


func _test_rose() -> void:
	print("-- the Briar Rose")
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	var player := load("res://scenes/player/rose/player_rose.tscn").instantiate() as Node3D
	_stage.add_child(player)
	await _frames(6)
	var lily := (load(LILY) as PackedScene).instantiate() as MirrorLilyEnemy
	lily.position = Vector3(0, 0, -1.4)
	_stage.add_child(lily)
	await _frames(3)
	player.movement.snap_face_direction(Vector3.FORWARD)
	player.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	await _frames(40)
	_check(lily.is_turned, "Her first quick stab turns the glass")
	await _close()
