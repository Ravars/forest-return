extends SceneTree
## Danger doors and sealed cages: when they are offered, what each rule does, and what they pay.

const RUN := preload("res://scenes/rooms/floor1_run.tscn")
const MIN_CHECKS := 28

var _failures: int = 0
var _checks: int = 0
var _run: RoomRunManager = null


func _init() -> void:
	_run_tests.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", what)
	if not ok:
		_failures += 1


func _wait(seconds: float, done: Callable = Callable()) -> bool:
	var passed := 0.0
	while passed < seconds:
		await physics_frame
		passed += root.get_physics_process_delta_time()
		if done.is_valid() and done.call():
			return true
	return false


func _leave_by(door: RoomExitDoor) -> void:
	door.door_chosen.emit(door)
	await _wait(0.2)


func _run_tests() -> void:
	seed(5)
	PlayerForms.select(0, PlayerForms.TANK)
	_run = RUN.instantiate() as RoomRunManager
	_run.auto_change_scene_to_boss = false
	_run.room_pool = _run.room_pool.duplicate() as FloorRoomPool
	_run.room_pool.hideout_door_chance = 0.0
	_run.room_pool.chamber_scene_path = ""
	root.add_child(_run)
	current_scene = _run
	await _wait(0.2)
	await _test_doors()
	await _test_rules()
	await _test_cage()
	_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _danger_doors() -> Array:
	return _run.active_doors.filter(func(d: RoomExitDoor) -> bool: return d.danger_id != &"")


func _test_doors() -> void:
	print("--- Doors")
	_check(not _run.offers_risks(), "Room 1 is free of risks")
	_run.force_win_current_room()
	await _wait(0.1)
	_check(_danger_doors().is_empty() and _run.active_cage == null, "No danger door and no cage in room 1")
	await _leave_by(_run.active_doors[0])
	_run.cages_this_floor = 1 # Its own test comes later.
	_run.force_win_current_room()
	await _wait(0.1)
	var seen := 0
	var fair := true
	for i in 200:
		_run._roll_door_rewards()
		var risky := _danger_doors()
		seen += risky.size()
		fair = fair and risky.size() <= 1 and risky.all(func(d: RoomExitDoor) -> bool: return RunRewards.is_power(d.reward_id))
	_check(seen > 40 and seen < 120, "About four choices in ten have one (%d of 200)" % seen)
	_check(fair, "Never two at once, and always with a power behind it")
	var last := _run.active_doors.back() as RoomExitDoor
	last.set_destination(RoomExitDoor.DoorDestination.RAT_HIDEOUT)
	RunPowers.grafts_found = 1 # Else the only fight door left holds the graft.
	seen = 0
	for i in 200:
		_run._roll_door_rewards()
		seen += _danger_doors().size()
	_check(seen > 20 and last.danger_id == &"", "Beside a rat door there can be danger too, never on the rat door (%d of 200)" % seen)
	last.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
	while _danger_doors().is_empty():
		_run._roll_door_rewards()
	var door: RoomExitDoor = _danger_doors()[0]
	var reward := door.reward_id
	door.set_danger(RoomDanger.PLATED)
	_check(door._beacon_material.albedo_color == RoomExitDoor.COLOR_DANGER_UNLOCKED, "The door is red")
	await _leave_by(door)
	_check(_run.room_danger == RoomDanger.PLATED and _run.room_reward == reward, "The room behind has the rule and the reward of its door")
	_run.force_win_current_room()
	await _wait(0.1)
	_check(RunPowers.unclaimed.back()["min_level"] == RoomDanger.REWARD_LEVEL, "It pays a power of level 2 or more")
	_run._roll_door_rewards()
	for d in _run.active_doors:
		d.set_danger(&"")
	await _leave_by(_run.active_doors[0])
	_check(_run.room_danger == &"" and _run.get_reward_level() == 1, "The rule ends with its room")


func _fight(danger: StringName) -> EnemyBase:
	_run.room_danger = danger
	_run.load_room(_run.current_room_scene, false)
	_run.wave_director.trigger_encounter_now()
	await _wait(4.0, func() -> bool: return not _run.active_enemies.is_empty())
	return _run.active_enemies[0]


func _test_rules() -> void:
	print("--- Rules")
	_run.room_danger = RoomDanger.SWARM
	_run.load_room(_run.current_room_scene, false)
	_check(_run.wave_director.total_waves == _run.current_encounter.waves.size() + 1, "One More Wave adds a wave and leaves the shared encounter alone")
	var enemy := await _fight(&"")
	var normal: EnemyStats = enemy.stats
	_check(enemy.health.max_health == normal.max_health, "No rule, no change")
	enemy = await _fight(RoomDanger.PLATED)
	_check(is_equal_approx(enemy.health.max_health, enemy.stats.max_health * RoomDanger.PLATE_HEALTH) and is_equal_approx(enemy.health.current_health, enemy.health.max_health), "Thick Plates: 40% more health")
	enemy = await _fight(RoomDanger.OVERCLOCKED)
	var original := (load(enemy.scene_file_path) as PackedScene).instantiate() as EnemyBase
	_check(enemy.movement.stats.move_speed > original.stats.move_speed and enemy.stats.state_transition_delay < original.stats.state_transition_delay, "Overclocked: faster, and shorter waits")
	original.free()
	enemy = await _fight(RoomDanger.UNSTABLE)
	for other in _run.active_enemies:
		other.start_state_delay(99.0)
	var player := _run.player
	player.global_position = enemy.global_position + Vector3(1.0, 0.0, 0.0)
	var before := player.health.current_health
	var blasts := []
	player.hurtbox.hit_received.connect(func(hit: HitData) -> void: if hit.source == null and hit.damage == RoomDanger.BLAST_DAMAGE: blasts.append(hit))
	enemy.health.apply_damage(HitData.create(99999.0))
	await _wait(0.4)
	_check(blasts.is_empty(), "Unstable: there is time to get away")
	_check(await _wait(1.2, func() -> bool: return not blasts.is_empty()) and player.health.current_health < before, "Unstable: it blows up and hurts who stayed")
	player.health.heal(999.0)


func _hatches() -> Array:
	return _run.current_room_instance.get_children().filter(func(n: Node) -> bool: return n is FloorHatch)


func _test_cage() -> void:
	print("--- Cage")
	_run.room_danger = &""
	# Rewards nobody took pile up around the player, and touching one pauses the game.
	RunPowers.unclaimed.clear()
	_run.load_room(_run.current_room_scene, false)
	_run.cages_this_floor = 1
	await _wait(0.1)
	_run.force_win_current_room()
	await _wait(0.1)
	_check(not _run.can_offer_cage(), "One cage a floor")
	_run.cages_this_floor = 0
	_check(_run.can_offer_cage(), "A cleared room can have a cage")
	var cage := _run.place_cage()
	_check(cage != null and _run.active_doors.all(func(d: RoomExitDoor) -> bool: return d.global_position.distance_to(cage.global_position) >= _run.CAGE_DOOR_DISTANCE), "It rises away from the doors")
	_check(get_nodes_in_group(&"reward_pod").all(func(pod: Node3D) -> bool: return pod.global_position.distance_to(cage.global_position) >= _run.CAGE_POD_DISTANCE), "It never stands on a reward")
	var signs := _run.active_doors.map(func(d: RoomExitDoor) -> StringName: return d.reward_id)
	var pods := RunPowers.unclaimed.size()
	var family := cage.family
	cage._hurtbox.receive_hit(HitData.create(50.0))
	_check(cage._hits_left == SealedCage.HITS, "Only players can break it")
	for i in SealedCage.HITS:
		cage._hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.MID, 1.0, Vector3.FORWARD, _run.player))
	_check(not _run.is_room_cleared() and _run.active_doors.all(func(d: RoomExitDoor) -> bool: return not d.is_unlocked), "Breaking it locks the doors")
	await _wait(0.5)
	_check(_hatches().is_empty() and _run.active_enemies.is_empty(), "There is a moment before anything comes")
	_check(await _wait(1.0, func() -> bool: return not _hatches().is_empty()), "Then hatches warn in the floor")
	_check(_hatches().all(func(h: FloorHatch) -> bool: return h.global_position.distance_to(_run.player.global_position) >= RoomWaveDirector.AMBUSH_PLAYER_DISTANCE), "None of them under the player")
	_check(await _wait(3.0, func() -> bool: return _run.wave_director._alive_in_wave > 0), "Robots come up")
	var robot := _run.active_enemies[0]
	_check(robot.can_process() and absf(robot.global_position.y - _hatches()[0].global_position.y) < 0.3, "They stand on the floor, ready to fight")
	_run.force_win_current_room()
	await _wait(0.2)
	_check(_run.is_room_cleared() and _run.active_doors.all(func(d: RoomExitDoor) -> bool: return d.is_unlocked), "The doors open again")
	_check(_run.active_doors.map(func(d: RoomExitDoor) -> StringName: return d.reward_id) == signs, "They lead where they did before")
	var paid: Dictionary = RunPowers.unclaimed.back()
	_check(RunPowers.unclaimed.size() == pods + 1 and paid["id"] == family and paid["min_level"] == 2, "The plant inside gives a power of level 2 or more")
