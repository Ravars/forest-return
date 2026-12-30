extends SceneTree
## Floor 4's first four enemies and their fights. Parts: cholla | drone | bruiser | cereus | fights (none = all).
## Run with --fixed-fps 60.

const ENEMY := "res://scenes/enemies/%s/%s.tscn"
const SAGUARO := "res://scenes/environment/floor4/saguaro.tscn"
const SANDSTONE := "res://scenes/environment/floor4/sandstone.tscn"

var _failures := 0
var _stage: Node3D
var _tank: PlayerTank


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  [PASS] " if ok else "  [FAIL] ", text)
	if not ok:
		_failures += 1


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	for part: String in ["cholla", "drone", "bruiser", "cereus", "fights"]:
		if parts.is_empty() or parts.has(part):
			print("== ", part)
			await call("_test_" + part)
	print("FLOOR 4 ENEMIES: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _open(tank_at: Vector3) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_tank.position = tank_at
	_stage.add_child(_tank)
	await _frames(4)


func _close() -> void:
	_stage.queue_free()
	await _frames(3)


func _box(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = at
	_stage.add_child(body)


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	_stage.add_child(node)
	return node


func _enemy(id: String, at: Vector3) -> EnemyBase:
	return _add(ENEMY % [id, id], at) as EnemyBase


## Stands still, so numbers can be compared.
func _dummy(at: Vector3) -> EnemyBase:
	var foe := _enemy("compactor", at)
	foe.set_physics_process(false)
	foe.set_process(false)
	foe.health.max_health = 500.0
	foe.health.current_health = 500.0
	return foe


func _state(enemy: EnemyBase) -> StringName:
	return enemy.state_machine.get_current_state_name()


func _until(enemy: EnemyBase, state: StringName, limit: int = 400) -> bool:
	for _i in limit:
		if not is_instance_valid(enemy):
			return false
		if _state(enemy) == state:
			return true
		await physics_frame
	return false


func _hit(damage: float, direction: Vector3, heavy: bool = false, source: Node3D = null) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, direction, _tank if source == null else source)


func _check_clips(enemy: EnemyBase, extra: Array[StringName] = []) -> void:
	var missing: Array[StringName] = []
	for state in enemy.state_machine.get_state_names() + extra:
		if not enemy.anim_controller.has_clip(state):
			missing.append(state)
	_check(missing.is_empty(), "Every state has its animation %s" % [missing])
	var silent: Array[String] = []
	var map: Dictionary = enemy.audio_controller._state_map
	for state: StringName in map:
		if not enemy.state_machine.has_state(state) or not ResourceLoader.exists(String(map[state]).trim_prefix("loop:")):
			silent.append(state)
	_check(not map.is_empty() and silent.is_empty(), "Every sound exists and belongs to a state %s" % [silent])


func _kill(enemy: EnemyBase) -> void:
	enemy.set(&"free_on_death", true)
	enemy.hurtbox.receive_hit(_hit(9999.0, Vector3.FORWARD))
	_check(_state(enemy) == &"Death" and enemy.health.is_dead, "Dies")
	await _frames(int(enemy.stats.death_duration * 60.0) + 10)
	_check(not is_instance_valid(enemy), "and leaves")


# ---------------------------------------------------------------- 19

func _test_cholla() -> void:
	await _open(Vector3(0, 0, 5))
	var cholla := _enemy("cholla_burr", Vector3.ZERO) as ChollaBurrEnemy
	await _frames(2)
	_check_clips(cholla)
	_check(is_equal_approx(cholla.health.max_health, 30.0) and is_equal_approx(cholla.stats.move_speed, 4.4), "30 health, speed 4.4")
	var before := _tank.health.current_health
	_check(await _until(cholla, &"Throw", 300), "Throws from a distance")
	_check(cholla.global_position.distance_to(_tank.global_position) > 2.5, "It does not come close")
	await _frames(70)
	var cling := _tank.get_node_or_null(^"ClingingBurrs") as ClingingBurrs
	_check(cling != null and cling.get_count() == 1, "The burr sticks")
	cholla.set_process(false)
	cholla.set_physics_process(false)
	await _frames(int(4.2 * 60.0))
	var lost := before - _tank.health.current_health
	_check(not is_instance_valid(cling), "It falls off by itself")
	_check(lost >= 10.5 and lost <= 13.5, "Left alone, a burr costs about 12 (%.1f)" % lost)

	# More burrs do not hurt more.
	before = _tank.health.current_health
	for i in 3:
		cling = ClingingBurrs.stick(_tank, cholla.get_burr_mesh(), cholla.burr_data, cholla)
	await _frames(60)
	lost = before - _tank.health.current_health
	_check(lost >= 2.9 and lost <= 4.6, "Three burrs still prick for 3 a second (%.1f)" % lost)
	var foe := _dummy(_tank.global_position + Vector3(3, 0, 0))
	var far := _dummy(_tank.global_position + Vector3(12, 0, 0))
	await _frames(3)
	var count := [0]
	cling.shaken.connect(func(n: int) -> void: count[0] = n)
	before = _tank.health.current_health
	var cholla_before := cholla.health.current_health
	_tank.state_machine.transition_to(&"Dash_RootStep", {}, true)
	await _frames(60)
	_check(count[0] == 3 and _tank.get_node_or_null(^"ClingingBurrs") == null, "A dash shakes all three off")
	_check(is_equal_approx(_tank.health.current_health, before), "and the pricking stops")
	var dealt := 500.0 - foe.health.current_health + cholla_before - cholla.health.current_health
	_check(is_equal_approx(dealt, 36.0), "They fly onto the enemies near by, 12 each (%.1f)" % dealt)
	_check(is_equal_approx(far.health.current_health, 500.0), "but not onto one far away")

	# Dashing through a flying one, and sending one home.
	var burr := ChollaBurrProjectile.throw_at_player(cholla, Vector3.BACK)
	burr.global_position = _tank.global_position + Vector3(0, 1, -0.3)
	_tank.hurtbox.invulnerable = true
	await _frames(10)
	_check(_tank.get_node_or_null(^"ClingingBurrs") == null, "A burr does not stick to a dashing player")
	_tank.hurtbox.invulnerable = false
	if is_instance_valid(burr):
		burr.queue_free()
	await _close()

	await _open(Vector3(0, 0, 5))
	cholla = _enemy("cholla_burr", Vector3.ZERO) as ChollaBurrEnemy
	cholla.set_physics_process(false)
	await _frames(2)
	burr = ChollaBurrProjectile.throw_at_player(cholla, Vector3.BACK)
	burr.global_position = Vector3(0, 1, 3)
	var sent := ProjectileReflector.reflect_around(_tank, _tank.global_position, 3.5)
	_check(sent.has(burr) and burr.is_players(), "The Tank's root slam turns a burr round")
	await _frames(40)
	_check(is_equal_approx(cholla.health.current_health, 18.0), "and it hurts its thrower (%.1f)" % cholla.health.current_health)
	cholla.set_physics_process(true)
	cholla.burrs = 0
	_check(await _until(cholla, &"Regrow", 120), "Out of burrs it stops to grow new ones")
	_check(is_equal_approx(cholla.health.damage_multiplier, 1.4), "and takes more damage")
	cholla.hurtbox.receive_hit(_hit(1.0, Vector3.FORWARD))
	_check(_state(cholla) == &"Regrow", "A light hit does not end that")
	_check(await _until(cholla, &"Scuttle", 160) and cholla.burrs == 3 and is_equal_approx(cholla.health.damage_multiplier, 1.0), "Then it has three again")
	await _kill(cholla)
	await _close()


# ---------------------------------------------------------------- 20

func _test_drone() -> void:
	await _open(Vector3(0, 0, 6))
	var drone := _enemy("tumble_drone", Vector3.ZERO) as TumbleDroneEnemy
	await _frames(2)
	_check_clips(drone)
	_check(is_equal_approx(drone.health.max_health, 55.0), "55 health")
	var before := _tank.health.current_health
	_check(await _until(drone, &"Roll_Windup", 200), "Winds up")
	_check(drone.vfx._warnings.size() == 1, "A lane is drawn")
	var way := drone.roll_direction
	_tank.global_position += Vector3(3.5, 0, 0)
	_check(await _until(drone, &"Roll_AttackLoop", 90) and drone.roll_direction.is_equal_approx(way), "It rolls down the lane it drew")
	var start := drone.global_position
	_check(await _until(drone, &"Roll_Stop", 200), "and stops at its end")
	var rolled := start.distance_to(drone.global_position)
	_check(absf(rolled - drone.drone_data.roll_distance) < 0.6, "%.1f m long" % rolled)
	_check(is_equal_approx(_tank.health.current_health, before), "Stepping aside dodges it")
	await _close()

	await _open(Vector3(0, 0, 4))
	drone = _enemy("tumble_drone", Vector3.ZERO) as TumbleDroneEnemy
	await _frames(2)
	before = _tank.health.current_health
	await _until(drone, &"Roll_Stop", 400)
	_check(is_equal_approx(before - _tank.health.current_health, 14.0), "Standing in the lane costs 14, once (%.1f)" % (before - _tank.health.current_health))
	await _close()

	# Hit back through two enemies, past one that stands aside.
	await _open(Vector3(0, 0, 5))
	drone = _enemy("tumble_drone", Vector3(0, 0, 1)) as TumbleDroneEnemy
	var near := _dummy(Vector3(0, 0, -3))
	var behind := _dummy(Vector3(0.3, 0, -6))
	var aside := _dummy(Vector3(6, 0, -3))
	_check(await _until(drone, &"Roll_AttackLoop", 300), "Rolling")
	await _frames(6)
	before = _tank.health.current_health
	drone.hurtbox.receive_hit(_hit(5.0, Vector3.FORWARD))
	_check(drone.is_hit_back and _state(drone) == &"Roll_AttackLoop", "A light hit sends it back")
	_check(is_equal_approx(drone.health.current_health, 50.0), "and hurts it too")
	_check(await _until(drone, &"Dizzy", 200), "It ends up dizzy")
	_check(is_equal_approx(near.health.current_health, 478.0) and is_equal_approx(behind.health.current_health, 478.0), "22 to each enemy in its way (%.0f, %.0f)" % [near.health.current_health, behind.health.current_health])
	_check(is_equal_approx(aside.health.current_health, 500.0) and is_equal_approx(_tank.health.current_health, before), "Nobody else is hurt")
	_check(is_equal_approx(drone.health.damage_multiplier, 1.4), "Dizzy: takes more damage")
	_check(await _until(drone, &"Drift", 150) and is_equal_approx(drone.health.damage_multiplier, 1.0), "Then it comes round")
	await _close()

	# Saguaros fall both ways; rock stops it.
	for back: bool in [false, true]:
		await _open(Vector3(0, 0, 7) if not back else Vector3(0, 0, 4))
		var cactus := _add(SAGUARO, Vector3(0, 0, 3.5) if not back else Vector3(0, 0, -4)) as ShadeCover
		drone = _enemy("tumble_drone", Vector3.ZERO) as TumbleDroneEnemy
		await _frames(3)
		drone.sensor.set_target(_tank, true)
		drone.state_machine.transition_to(&"Roll_Windup", {}, true)
		await _until(drone, &"Roll_AttackLoop", 90)
		if back:
			drone.hurtbox.receive_hit(_hit(1.0, Vector3.FORWARD))
		await _frames(50)
		_check((not is_instance_valid(cactus) or cactus.is_broken) and _state(drone) != &"Dizzy", "It flattens a saguaro %s and goes on" % ("when hit back" if back else "on its own"))
		await _close()
	await _open(Vector3(0, 0, 8))
	_add(SANDSTONE, Vector3(0, 0, 4))
	drone = _enemy("tumble_drone", Vector3.ZERO) as TumbleDroneEnemy
	await _frames(3)
	drone.sensor.set_target(_tank, true)
	drone.state_machine.transition_to(&"Roll_Windup", {}, true)
	_check(await _until(drone, &"Dizzy", 160), "Sandstone stops it and leaves it dizzy")
	await _kill(drone)
	await _close()


# ---------------------------------------------------------------- 21

func _test_bruiser() -> void:
	await _open(Vector3(0, 0, 6))
	var bruiser := _enemy("saguaro_bruiser", Vector3.ZERO) as SaguaroBruiserEnemy
	await _frames(2)
	_check_clips(bruiser)
	_check(is_equal_approx(bruiser.health.max_health, 150.0) and is_equal_approx(bruiser.stats.move_speed, 2.0), "150 health, speed 2.0")
	_check(await _until(bruiser, &"Walk", 60), "Walks up")
	var seen := {}
	for _i in 1500:
		var now := _state(bruiser)
		if now in [&"Hook", &"Slam", &"Clap"]:
			seen[now] = true
		_tank.health.current_health = _tank.health.max_health
		_tank.global_position = bruiser.global_position + bruiser.movement.get_forward() * 2.2
		await physics_frame
		if seen.size() == 3:
			break
	_check(seen.size() == 3, "Uses all three blows %s" % [seen.keys()])
	for blow: Array in [[&"Hook", 18.0, Vector3(-1.6, 0, -1.2), Vector3(0, 0, 2.0)], [&"Slam", 22.0, Vector3(0, 0, -1.8), Vector3(2.3, 0, -1.7)], [&"Clap", 26.0, Vector3(1.5, 0, -1.8), Vector3(0, 0, 2.0)]]:
		for safe: bool in [false, true]:
			await _until(bruiser, &"Idle", 200)
			bruiser.start_attack_cooldown(99.0)
			_tank.global_position = bruiser.global_position + bruiser.movement.get_forward() * 2.0
			_tank.health.current_health = _tank.health.max_health
			bruiser.state_machine.transition_to(StringName(blow[0] + "_Windup"), {}, true)
			await _frames(3)
			_check(bruiser.vfx._warnings.size() == 1 or safe, "%s: its shape is drawn" % blow[0])
			_tank.global_position = bruiser.global_transform * (blow[3 if safe else 2] as Vector3)
			var before := _tank.health.current_health
			var spot := bruiser.global_position
			await _until(bruiser, &"Recover", 120)
			var lost := before - _tank.health.current_health
			_check(is_equal_approx(lost, 0.0 if safe else _tank.damage_taken_from(blow[1])), "%s costs %.0f %s the shape" % [blow[0], lost, "outside" if safe else "inside"])
			_check(spot.distance_to(bruiser.global_position) < 0.15 or safe, "and it does not lunge")
	await _close()

	# Arms.
	await _open(Vector3(0, 0, 2.2))
	bruiser = _enemy("saguaro_bruiser", Vector3.ZERO) as SaguaroBruiserEnemy
	bruiser.health.max_health = 400.0
	bruiser.health.current_health = 400.0
	await _frames(3)
	var left := Node3D.new()
	_stage.add_child(left)
	bruiser.sensor.set_target(_tank, true)
	bruiser.start_attack_cooldown(99.0)
	left.global_position = bruiser.global_transform * Vector3(-2, 0, 0)
	bruiser.hurtbox.receive_hit(_hit(30.0, bruiser.global_basis.x, false, left))
	_check(bruiser.has_arm(&"L") and is_equal_approx(bruiser.arm_health[&"L"], 10.0) and is_equal_approx(bruiser.arm_health[&"R"], 40.0), "Hits from its left wear down the left arm")
	bruiser.hurtbox.receive_hit(_hit(12.0, bruiser.global_basis.x, false, left))
	_check(not bruiser.has_arm(&"L") and _state(bruiser) == &"Arm_Break", "It breaks at 40")
	_check(not (bruiser._arms[&"L"] as Node3D).visible and (bruiser._stumps[&"L"] as Node3D).visible, "and is gone")
	_check(not bruiser.can_use(&"Hook") and not bruiser.can_use(&"Clap") and bruiser.can_use(&"Slam"), "Only the slam is left")
	_check(is_equal_approx(bruiser.health.current_health, 358.0), "The body took the same damage")
	await _until(bruiser, &"Idle", 120)
	bruiser.state_machine.transition_to(&"Slam_Windup", {}, true)
	await _frames(5)
	bruiser.hurtbox.receive_hit(_hit(45.0, -bruiser.movement.get_forward()))
	_check(not bruiser.has_arm(&"R") and _state(bruiser) == &"Arm_Break" and bruiser.vfx._warnings.is_empty(), "Hitting the raised arm from the front breaks it and stops the slam")
	bruiser._attack_cooldown_remaining = 0.0
	await _until(bruiser, &"Idle", 120)
	bruiser._attack_cooldown_remaining = 0.0
	bruiser._state_delay_remaining = 0.0
	_check(bruiser.choose_attack() == &"" and is_equal_approx(bruiser.health.damage_multiplier, 1.4), "Without arms it cannot strike, and takes more damage")
	await _kill(bruiser)
	await _close()


# ---------------------------------------------------------------- 22

func _noon() -> NoonCycle:
	var noon := NoonCycle.new()
	noon.start_delay = 999.0
	_stage.add_child(noon)
	return noon


func _test_cereus() -> void:
	await _open(Vector3(0, 0, 6))
	var cereus := _enemy("night_cereus", Vector3.ZERO) as NightCereusEnemy
	await _frames(2)
	_check_clips(cereus, [&"Wilt_In"])
	_check(is_equal_approx(cereus.health.max_health, 70.0) and is_equal_approx(cereus.stats.move_speed, 2.6), "70 health, speed 2.6")
	cereus.state_machine.transition_to(&"Idle_Closed", {}, true)
	cereus.hurtbox.receive_hit(_hit(20.0, Vector3.FORWARD))
	_check(is_equal_approx(cereus.health.current_health, 65.0), "Shut, it takes a quarter (%.1f left)" % cereus.health.current_health)
	var fans: Array = []
	cereus.petals_fired.connect(func(p: Array) -> void: fans.append(p))
	_check(await _until(cereus, &"Aim", 120) and cereus.vfx._warnings.size() == 5, "Without a Noon it opens anywhere and draws five lanes")
	var before := _tank.health.current_health
	await _until(cereus, &"Idle_Open", 120)
	_check(fans.size() == 1 and fans[0].size() == 5, "Fires five petals")
	await _frames(60)
	_check(is_equal_approx(before - _tank.health.current_health, _tank.damage_taken_from(10.0)), "One light hit (%.1f)" % (before - _tank.health.current_health))
	var health := cereus.health.current_health
	cereus.hurtbox.receive_hit(_hit(20.0, Vector3.FORWARD))
	_check(is_equal_approx(cereus.health.current_health, health - 20.0), "Open, it takes full damage")
	await _close()

	# Shade: walks to the cover, opens there, loses it, wilts at Noon.
	await _open(Vector3(4, 0, 9))
	var noon := _noon()
	var cover := _add(SAGUARO, Vector3(0, 0, 0)) as ShadeCover
	cereus = _enemy("night_cereus", Vector3(-6, 0, 2)) as NightCereusEnemy
	await _frames(3)
	_check(not cereus.is_in_shade(), "Starts in the sun")
	_check(await _until(cereus, &"Walk", 60) and cereus.is_closed, "Walks shut")
	_check(cereus.spot_cover == cover, "towards the saguaro's shade")
	_check(await _until(cereus, &"Open", 420), "Opens when it gets there")
	_check(cover.shades(cereus.global_position, noon.coming_toward()), "in the shade the next Noon will throw")
	var other := _enemy("night_cereus", Vector3(8, 0, -2)) as NightCereusEnemy
	await _frames(3)
	other.sensor.set_target(_tank, true)
	_check(not other.find_spot() or other.spot.distance_to(cereus.global_position) >= 1.3, "Two never want the same spot")
	other.queue_free()
	noon.call_noon()
	await _frames(int(noon.warning_time * 60.0) + 20)
	_check(noon.phase == NoonCycle.Phase.FLARE and _state(cereus) != &"Wilt", "Noon does not touch it in the shade")
	await _frames(int(noon.flare_time * 60.0) + 10)
	_check(noon.phase == NoonCycle.Phase.CALM, "Noon passes")
	_check(await _until(cereus, &"Walk", 200), "The sun has changed sides, so it moves")
	_check(await _until(cereus, &"Open", 420), "and opens on the other side")
	noon.call_noon()
	await _frames(60)
	cover.shatter()
	await _until(cereus, &"Wilt", 200)
	_check(_state(cereus) == &"Wilt" and noon.phase == NoonCycle.Phase.FLARE, "Without its cover it wilts")
	health = cereus.health.current_health
	cereus.hurtbox.receive_hit(_hit(10.0, Vector3.FORWARD, true))
	_check(is_equal_approx(health - cereus.health.current_health, 16.0) and _state(cereus) == &"Wilt", "Wilted, it takes 1.6 times the damage")
	var wilts := [0]
	cereus.wilted.connect(func() -> void: wilts[0] += 1)
	_check(await _until(cereus, &"Idle_Closed", 200) and wilts[0] == 0, "It recovers, once per Noon")
	await _frames(int(noon.flare_time * 60.0) + 10)
	_check(await _until(cereus, &"Idle_Open", 300), "With no shade left in the room it opens in the sun")
	await _kill(cereus)
	await _close()


# ---------------------------------------------------------------- fights

func _test_fights() -> void:
	var pool := load("res://resources/rooms/floor4_room_pool.tres") as FloorRoomPool
	_check(pool.encounter_pool.size() == 5, "Five fights")
	for fight in pool.encounter_pool:
		var ok := fight.waves.size() == 2
		var most := 0
		for wave in fight.waves:
			var count := 0
			for entry in wave.entries:
				ok = ok and entry.enemy_scene != null
				count += entry.max_count
			most = maxi(most, count)
		_check(ok and most <= pool.max_enemies_per_room, "%s: both waves are filled, %d at most" % [fight.encounter_name, most])
	var catalog := load("res://resources/test/default_enemy_test_catalog.tres")
	var listed := 0
	for entry in catalog.entries:
		listed += 1 if entry.category == "Floor 4" else 0
	_check(listed == 4, "All four are in the enemy test arena")
	# Every new enemy gets about in a real room and uses its attack.
	for room_name: String in ["room_01_saguaro_court", "room_05_cactus_nursery"]:
		var room := (load("res://scenes/rooms/floor4/%s.tscn" % room_name) as PackedScene).instantiate() as Node3D
		_stage = Node3D.new()
		root.add_child(_stage)
		_stage.add_child(room)
		_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
		_tank.position = Vector3(0, 0.1, 5)
		_stage.add_child(_tank)
		await _frames(4)
		var attacks := {"cholla_burr": &"Throw", "tumble_drone": &"Roll_AttackLoop", "saguaro_bruiser": &"Recover", "night_cereus": &"Fire"}
		var foes := {}
		var spots := [Vector3(-6, 0.1, -4), Vector3(6, 0.1, -4), Vector3(-3, 0.1, -5), Vector3(3, 0.1, -5)]
		for id: String in attacks:
			foes[id] = _enemy(id, spots.pop_back())
		var used := {}
		for _i in 1500:
			_tank.health.current_health = _tank.health.max_health
			for id: String in foes:
				(foes[id] as EnemyBase).health.current_health = (foes[id] as EnemyBase).health.max_health
				if _state(foes[id]) == attacks[id]:
					used[id] = true
			if used.size() == 4:
				break
			await physics_frame
		_check(used.size() == 4, "%s: all four attack %s" % [room_name, used.keys()])
		var fallen: Array = []
		for id: String in foes:
			if (foes[id] as Node3D).global_position.y < -0.5:
				fallen.append(id)
		_check(fallen.is_empty(), "%s: nobody falls out %s" % [room_name, fallen])
		await _close()
