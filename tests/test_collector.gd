extends SceneTree
## The Collector: when it is sent, what it remembers between runs, each of its attacks, its rage and its cage, being driven off three times and
## finished at the fourth meeting, and its visit to a real room. Run one part: -- rules|moves|special|open|visits

const ROOM := "res://scenes/rooms/floor2_run.tscn"
const SCENE := "res://scenes/enemies/collector/collector.tscn"
const ARENA := preload("res://scenes/test/power_test_arena.tscn")
const MIN_CHECKS := 90

## Parts can run side by side, so each has its own saves.
var part: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
var _failures: int = 0
var _checks: int = 0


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


func _clean() -> void:
	for file: String in [HubGarden.path, StoryState.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _run_tests() -> void:
	seed(7)
	HubGarden.path = "user://test_collector%s.cfg" % part
	StoryState.path = "user://test_collector_story%s.cfg" % part
	_clean()
	HubGarden.load_save()
	StoryState.load_save()
	if part == "" or part == "rules":
		_test_rules()
	StoryState.set_count(StoryState.BOSS_BEATEN, 1, CollectorHunt.WAKES_IT)
	if part == "" or part == "moves":
		await _in_arena(_test_moves)
	if part == "" or part == "special":
		await _in_arena(_test_special)
	if part == "" or part == "open":
		await _in_arena(_test_openings)
	if part == "" or part == "visits":
		await _test_visits()
	_clean()
	if part == "":
		_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _rolled(floor_code: String, room: int) -> int:
	var came := 0
	for i in 200:
		came += int(CollectorHunt.rolls(floor_code, room))
	return came


func _test_rules() -> void:
	print("--- Rules")
	_check(_rolled("FL-02", 3) == 0, "Nobody is sent before the Centipede is beaten")
	StoryState.set_count(StoryState.BOSS_BEATEN, 1, CollectorHunt.WAKES_IT)
	var came := _rolled("FL-02", 3)
	_check(came > 35 and came < 90, "Then it comes to about three rooms in ten (%d of 200)" % came)
	_check(_rolled("FL-01", 3) == 0 and _rolled("FL-03", 1) == 0, "Never on Floor 1 or in a first room")
	CollectorHunt.came_this_run = true
	_check(_rolled("FL-03", 3) == 0, "Once a run is enough")
	RunPowers.start_new_run()
	_check(not CollectorHunt.came_this_run, "The next run it can come again")
	CollectorHunt.floor_code = "FL-04"
	_check(is_equal_approx(CollectorHunt.max_health(), 588.0), "It is tougher on higher floors")
	CollectorHunt.floor_code = ""
	CollectorHunt.remember(0.4)
	StoryState.load_save()
	_check(is_equal_approx(CollectorHunt.health_left(), 0.4), "Its dents are saved")
	CollectorHunt.beat()
	_check(CollectorHunt.stage() == 1 and CollectorHunt.health_left() == 1.0, "Beaten once: the next meeting starts whole")
	for i in 3:
		CollectorHunt.beat()
	_check(CollectorHunt.is_finished() and _rolled("FL-03", 3) == 0, "After four meetings it never comes again")
	StoryState.set_count(CollectorHunt.STAGE, 0)


var arena: Node = null
var player: PlayerBase = null
var home: Vector3 = Vector3.ZERO


func _in_arena(test: Callable) -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	await _wait(0.5)
	for enemy in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	player = get_first_node_in_group(&"player") as PlayerBase
	home = player.global_position
	await test.call()
	StoryState.set_count(CollectorHunt.STAGE, 0)
	StoryState.set_count(CollectorHunt.HURT, 0)
	arena.queue_free()
	await _wait(0.3)


func _spawn(stage: int, distance: float = 5.5) -> CollectorEnemy:
	StoryState.set_count(CollectorHunt.STAGE, stage)
	StoryState.set_count(CollectorHunt.HURT, 0)
	var collector := (load(SCENE) as PackedScene).instantiate() as CollectorEnemy
	arena.add_child(collector)
	_place(collector, distance)
	collector.sensor.set_target(player, true)
	return collector


## Both back to where they were, the player healthy and the Collector with nothing planned.
func _place(c: CollectorEnemy, distance: float) -> void:
	player.global_position = home
	player.velocity = Vector3.ZERO
	player._mercy_remaining = 0.0
	player.health.current_health = player.health.max_health
	c.global_position = home + Vector3(0.0, 0.1, -distance)
	c.start_attack_cooldown(99.0)


func _attack(c: CollectorEnemy, state: StringName, distance: float) -> void:
	c.state_machine.transition_to(&"Stalk")
	_place(c, distance)
	await _wait(0.05)
	c.state_machine.transition_to(state, {"first": true})


func _state(c: CollectorEnemy) -> StringName:
	return c.state_machine.get_current_state_name()


func _is_hurt() -> bool:
	return player.health.current_health < player.health.max_health


func _reaches(c: CollectorEnemy, state: StringName, seconds: float) -> bool:
	return await _wait(seconds, func() -> bool: return _state(c) == state)


func _hit(c: CollectorEnemy, damage: float, poise: float = 0.0, way: Vector3 = Vector3.FORWARD) -> void:
	c.hurtbox.receive_hit(HitData.create(damage, HitData.HitStrength.MID, 1.0, way, player, poise))


func _dismiss(c: CollectorEnemy) -> void:
	c.queue_free()
	await _wait(0.1)


func _test_moves() -> void:
	print("--- Moves")
	for stage in 4:
		var c := _spawn(stage)
		var kept := c.rig.part(&"Coat").visible == (stage < 1) and c.rig.part(&"Claw").visible == (stage < 2) and c.rig.part(&"Hook").visible == (stage < 2) and c.rig.part(&"Hat").visible == (stage < 3)
		_check(kept and c.rig.part(&"Stump").visible == (stage >= 2), "Meeting %d: it shows what it has lost" % (stage + 1))
		var knows := c.brain.options(3.2) + c.brain.options(6.0)
		_check(knows.has(&"Hook") == (stage < 2), "The hook goes with the arm")
		_check(knows.has(&"Bombs") == (stage in [1, 2]), "The bombs go with the hat")
		_check(knows.has(&"Disc") == (stage > 0) and knows.has(&"Leap") == (stage == 3), "It knows: %s" % [knows])
		_check(knows.has(&"Combo") and knows.has(&"Sweep") and knows.has(&"Lunge_Windup"), "And the rest every time")
		var missing := c.state_machine.get_state_names().filter(func(id: StringName) -> bool: return c.brain.ATTACKS.has(id) and not c.brain.ATTACKS[id].size() == 4)
		_check(missing.is_empty(), "Every attack has a rule")
		c.brain.last_attack = &"Combo"
		c.brain.last_attack = &"Sweep"
		_check(not c.brain.options(3.2).has(&"Combo") and not c.brain.options(3.2).has(&"Sweep"), "It avoids its last two attacks")
		await _dismiss(c)
	var c := _spawn(0)
	_check(await _reaches(c, &"Stalk", 2.5), "It shows itself, then comes closer")
	_check(absf(c.global_position.y - home.y) < 0.5, "It stands on the floor")
	await _attack(c, &"Combo", 3.0)
	_check(await _wait(1.0, _is_hurt), "The first slash hits")
	var steps := {}
	var combo := c.state_machine.current_state as CollectorComboState
	await _wait(4.0, func() -> bool:
		if _state(c) == &"Combo":
			steps[combo._step] = true
		return _state(c) == &"Stalk")
	_check(steps.size() == 3 and _state(c) == &"Stalk", "Three blows, then a rest")
	await _attack(c, &"Combo", 3.0)
	await _wait(0.75)
	player.global_position = home + Vector3(0.0, 0.0, 6.0)
	_check(await _reaches(c, &"Stalk", 0.8), "It lets go of who gets away")
	await _attack(c, &"Sweep", 2.2)
	_check(await _wait(0.9, _is_hurt), "The sweep hits who is close")
	await _attack(c, &"Sweep", 4.6)
	await _wait(1.4)
	_check(not _is_hurt(), "And nobody else")
	var lunges := [0]
	c.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void: lunges[0] += int(to == &"Lunge_Dash"))
	await _attack(c, &"Lunge_Windup", 5.5)
	_check(await _reaches(c, &"Lunge_Stuck", 4.0) and lunges[0] == 1, "One lunge, and it is stuck")
	_check(_is_hurt(), "Whoever stays in the lane is hit")
	_check(c.health.damage_multiplier > 1.4, "Stuck, it takes more damage")
	_check(await _reaches(c, &"Stalk", 2.6) and is_equal_approx(c.health.damage_multiplier, 1.0), "Free again, it is as tough as before")
	await _dismiss(c)


func _test_special() -> void:
	print("--- Special attacks")
	var c := _spawn(0)
	await _attack(c, &"Hook", 7.0)
	_check(await _reaches(c, &"Combo", 2.5), "The hook catches, and the saw follows")
	_check(c.global_position.distance_to(player.global_position) < 4.0 and _is_hurt(), "The player was pulled in")
	_check(c.rig.part(&"Hook").visible, "The claw is back on its arm")
	await _attack(c, &"Hook", 7.0)
	await _wait(0.6)
	player.global_position = home + Vector3(5.0, 0.0, 0.0)
	_check(await _wait(1.2, func() -> bool: return c.health.damage_multiplier > 1.4), "A miss leaves it stuck")
	_check(not c.rig.part(&"Hook").visible and await _reaches(c, &"Stalk", 2.0) and c.rig.part(&"Hook").visible, "It tears the claw out again")
	await _dismiss(c)
	c = _spawn(1)
	for angry: bool in [false, true]:
		c.enraged = angry
		await _attack(c, &"Disc", 6.0)
		_check(await _wait(1.0, func() -> bool: return not c.rig.part(&"Saw").visible), "The blade leaves the arm")
		_check(await _wait(1.5, _is_hurt), "And hits who stands in its way")
		_check(await _reaches(c, &"Stalk", 5.0) and c.rig.part(&"Saw").visible, "It comes back%s" % (", after another go" if angry else ""))
	await _attack(c, &"Disc", 6.0)
	await _wait(1.0)
	c.stagger(1.0, "TEST")
	await _wait(0.1)
	_check(c.rig.part(&"Saw").visible and arena.find_children("*", "CollectorDisc", true, false).is_empty(), "Staggered, it has its blade back")
	c.enraged = false
	await _attack(c, &"Bombs", 7.0)
	_check(await _wait(2.2, _is_hurt), "A bomb hits who stands still")
	await _dismiss(c)
	c = _spawn(3)
	await _attack(c, &"Leap", 8.0)
	_check(await _wait(1.5, func() -> bool: return c.model_root.position.y > 10.0 and c.hurtbox.invulnerable), "It jumps out of reach")
	_check(await _wait(2.5, _is_hurt), "And lands on who stands still")
	_check(await _reaches(c, &"Stalk", 1.5) and not c.hurtbox.invulnerable and is_zero_approx(c.model_root.position.y), "Back on the floor it can be hit")
	await _dismiss(c)


func _test_openings() -> void:
	print("--- Rage, cage and stagger")
	var c := _spawn(0)
	await _attack(c, &"Stalk", 5.0)
	_hit(c, 1.0, CollectorEnemy.POISE + 1.0)
	_check(_state(c) == &"Stagger" and c.health.damage_multiplier > 1.4, "Enough heavy blows stagger it")
	_hit(c, 1.0, 999.0)
	_check(await _reaches(c, &"Stalk", 3.5), "It stands up again")
	_hit(c, 1.0, 999.0)
	_check(_state(c) != &"Stagger", "It cannot be staggered again straight away")
	c.health.current_health = c.health.max_health * 0.6
	_place(c, 6.0)
	c.start_attack_cooldown(0.0)
	c._state_delay_remaining = 0.0
	c.guard._patience = 0.0
	_check(c.brain.pick() == &"Drain", "Hurt, it wants to drink")
	c.start_attack_cooldown(99.0)
	c.state_machine.transition_to(&"Drain")
	var before := c.health.current_health
	_check(await _reaches(c, &"Stalk", 5.5), "Nobody stops it")
	_check(c.health.current_health > before + c.health.max_health * 0.14, "It has healed")
	await _attack(c, &"Drain", 5.0)
	player.health.current_health = 20.0
	await _wait(0.8)
	var lock := c.health.max_health * CollectorDrainState.LOCK
	_hit(c, lock * 0.6, 0.0, -c.movement.get_forward())
	_check(_state(c) == &"Drain", "From the front the lock holds longer")
	c.state_machine.transition_to(&"Stalk")
	c.state_machine.transition_to(&"Drain")
	_hit(c, lock * 0.6, 0.0, c.movement.get_forward())
	_check(_state(c) == &"Stagger" and player.health.current_health > 20.0, "From behind it breaks, and the sap goes to the player")
	c.state_machine.transition_to(&"Stalk")
	c.health.current_health = c.health.max_health * 0.49
	_place(c, 3.0)
	_check(await _reaches(c, &"Rage", 0.3), "At half health it rages")
	_check(await _wait(0.8, _is_hurt) and c.enraged and c.guard.is_up(), "It pushes everybody away")
	_check(await _reaches(c, &"Stalk", 1.5), "And goes on")
	await _wait(0.3)
	_check(_state(c) != &"Rage", "Only once")
	c.guard._guard_left = 0.0
	await _attack(c, &"Sweep", 2.0)
	_check(await _reaches(c, &"Stagger", 4.0), "Raging it spins until it is dizzy")
	_check(await _reaches(c, &"Stalk", 2.5), "Then recovers")
	var lunges := [0]
	c.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void: lunges[0] += int(to == &"Lunge_Dash"))
	await _attack(c, &"Lunge_Windup", 6.0)
	_check(await _reaches(c, &"Lunge_Stuck", 5.0) and lunges[0] == 2, "And lunges once more than before")
	await _dismiss(c)
	c = _spawn(2)
	c.health.apply_damage(HitData.create(c.health.max_health * 0.4))
	await _dismiss(c)
	_check(is_equal_approx(CollectorHunt.health_left(), 0.6), "Leaving the fight, it keeps its dents")
	var back := (load(SCENE) as PackedScene).instantiate() as CollectorEnemy
	arena.add_child(back)
	_check(is_equal_approx(back.health.get_health_ratio(), 0.6) and back.brain._drains_done == 1, "And brings them, without drinking for old wounds")
	back.health.is_dead = true
	await _dismiss(back)
	# Left alone with a player who stands still, it has to use everything it has.
	c = _spawn(1)
	c._attack_cooldown_remaining = 0.0
	var used := {}
	c.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void: used[to] = true)
	for i in 50:
		await _wait(0.5)
		player.health.current_health = player.health.max_health
		if i % 6 == 0:
			player.global_position = home + Vector3(0.0, 0.0, 3.0 if i % 12 == 0 else -3.0)
		if i == 25:
			c.health.current_health = c.health.max_health * 0.45
	var attacks := used.keys().filter(func(id: StringName) -> bool: return CollectorBrain.ATTACKS.has(id))
	_check(attacks.size() >= 3 and used.has(&"Rage"), "A free fight of 25 seconds: %s" % [attacks])
	await _dismiss(c)


func _test_visits() -> void:
	print("--- Visits")
	PlayerForms.select(0, PlayerForms.TANK)
	StoryState.set_count(CollectorHunt.STAGE, 0)
	var run := (load(ROOM) as PackedScene).instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	root.add_child(run)
	current_scene = run
	await _wait(0.5)
	var ui := run.find_children("*", "GameUIController", true, false)[0] as GameUIController
	run.force_win_current_room()
	_check(run.is_room_cleared() and run._hunt == null, "Skipping a room brings nobody")
	for stage in 4:
		RunPowers.scrap = 0
		RunPowers.seeds = 0
		CollectorHunt.came_this_run = false
		RunPowers.unclaimed.clear() # An opened reward would pause the game.
		run.current_room_index = 1 # Far from the boss.
		run.load_next_random_room()
		await _wait(0.3)
		run.player.hurtbox.ignores_hits = true
		run.skip_to_hunt()
		_check(not run.is_room_cleared() and CollectorHunt.came_this_run, "Meeting %d: the doors stay shut" % (stage + 1))
		_check(await _wait(5.0, func() -> bool: return is_instance_valid(run._collector)), "It lands")
		var c := run._collector
		await _wait(2.0)
		_check(ui.hud._boss_container.visible and c.state_machine.get_current_state_name() != &"Intro", "It has a health bar and comes closer")
		c.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY, 1.0, Vector3.FORWARD, run.player))
		_check(run.is_room_cleared() and not ui.hud._boss_container.visible, "Beaten: the room is won")
		_check(RunPowers.seeds >= CollectorHunt.SEEDS[stage] and RunPowers.scrap >= CollectorHunt.SCRAP[stage], "It pays scrap and seeds")
		_check(CollectorHunt.stage() == stage + 1, "It remembers")
		_check(c.state_machine.get_current_state_name() == (&"Death" if stage == 3 else &"Flee"), "It %s" % ("falls apart" if stage == 3 else "flees"))
		await _wait(3.0)
		_check(not is_instance_valid(c), "And is gone")
	_check(get_nodes_in_group(&"reward_pod").any(func(pod: RewardPod) -> bool: return pod.reward["min_level"] == 3), "The last meeting leaves a power of level 3")
	_check(CollectorHunt.is_finished() and not CollectorHunt.is_sent(), "The hunt is over")
	run.queue_free()
	await _wait(0.3)
