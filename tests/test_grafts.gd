extends SceneTree
## Grafts: who is offered which, when a door has one, and that each really changes the weapon.
## That every graft goes off at all is checked in test_run_powers.gd.

const ARENA := preload("res://scenes/test/power_test_arena.tscn")
const RUN := preload("res://scenes/rooms/floor1_run.tscn")
const MIN_CHECKS := 29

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


func _run_tests() -> void:
	seed(11)
	_test_offers()
	await _test_tank()
	await _test_stalker()
	await _test_rose()
	await _test_doors()
	_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _open(form: StringName) -> PlayerBase:
	PlayerForms.select(0, form)
	RunPowers.clear_all()
	var arena := ARENA.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(0.2)
	root.get_node(^"DevBoot").console.close_console()
	return CoopPlayerSpawner.find_player_by_index(arena, 0)


func _close() -> void:
	RunPowers.clear_all()
	current_scene.queue_free()
	current_scene = null
	PlayerForms.select(0, PlayerForms.TANK)
	await _wait(0.1)


func _dummy(player: PlayerBase, distance: float) -> EnemyBase:
	var enemy := PowerTryout.DUMMY_SCENE.instantiate() as EnemyBase
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.move_speed = 0.0
	enemy.stats.knockback_resistance = 1.0
	enemy.position = player.global_position + player.movement.get_forward() * distance
	player.get_parent().add_child(enemy)
	enemy.health.initialize(5000.0)
	enemy.start_state_delay(99.0)
	return enemy


func _count_hits(enemy: EnemyBase) -> Array:
	var hits := []
	enemy.hurtbox.hit_received.connect(func(hit: HitData) -> void: hits.append(hit))
	return hits


func _test_offers() -> void:
	print("--- Offers")
	RunPowers.start_new_run()
	for form in PlayerForms.ORDER:
		var offers := RunPowers.roll_grafts(0, form)
		_check(offers.size() == 3 and offers.all(func(o: Dictionary) -> bool: return o["power"].form == form), "%s is offered three grafts of its own" % PlayerForms.get_title(form))
	_check(RunPowers.roll_grafts(0, PlayerForms.SPROUT).is_empty(), "The Sprout has no weapon to graft")
	RunPowers.set_level(0, &"flung_maul", 1)
	_check(RunPowers.roll_grafts(0, PlayerForms.TANK).size() == 2, "An owned graft is not offered again")
	_check(not RunPowers.owns_family(0, "root"), "A graft does not count as a plant for the combined powers")
	_check(RunPowers.get_loose(0, PlayerForms.TANK).is_empty() and RunPowers.roll_upgrades(0).is_empty(), "The rats cannot take a graft, and it does not grow")
	_check(not RunPowers.graft_is_due("FL-01", 2) and RunPowers.graft_is_due("FL-01", 3), "The first graft waits for room 3")
	RunPowers.grafts_found = 1
	_check(not RunPowers.graft_is_due("FL-02", 4) and RunPowers.graft_is_due("FL-03", 1), "The second one waits for Floor 3")
	RunPowers.start_new_run()


func _test_tank() -> void:
	print("--- Tank")
	var tank := await _open(PlayerForms.TANK) as PlayerTank
	var maul := tank.visuals.find_child("Maul_Body", true, false) as MeshInstance3D
	var enemy := _dummy(tank, 5.0)
	var hits := _count_hits(enemy)
	RunPowers.set_level(0, &"flung_maul", 1)
	RunPowers.set_level(0, &"bramble_blow", 1)
	var aim := tank.movement.get_forward()
	tank.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "aim_direction": aim}, true)
	_check(await _wait(0.5, func() -> bool: return not maul.visible), "The maul leaves the hands")
	_check(await _wait(1.5, func() -> bool: return maul.visible), "The maul comes back")
	_check(hits.size() == 2, "It hits an enemy five metres away twice, out and back (%d)" % hits.size())
	_check(await _wait(1.5, func() -> bool: return current_scene.find_children("*", "BramblePatch", true, false).size() > 0), "A flung maul still counts as a heavy attack for Bramble Blow")
	RunPowers.clear_all()
	var combo := tank.combo_attacks.back() as PlayerAttackData
	RunPowers.set_level(0, &"one_great_swing", 1)
	_check(tank.get_combo_attack(0).animation_name == combo.animation_name and tank.get_combo_attack(0).damage > combo.damage and tank.get_combo_attack(1) == null, "One Great Swing: only the last swing is left, and it hits harder")
	enemy.queue_free()
	await _wait(0.6)
	var around: Array[Array] = []
	for distance: float in [2.2, -2.2]:
		around.append(_count_hits(_dummy(tank, distance)))
	var first := tank.get_combo_attack(0)
	tank.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	await _wait(first.total_duration * 0.9)
	_check(around[0].size() == 1 and around[1].size() == 1, "It hits in front and behind, once each (%d, %d)" % [around[0].size(), around[1].size()])
	_check(tank.get_combo_attack(0).total_duration < first.total_duration, "A swing that lands makes the next one faster")
	await _wait(PlayerTank.GREAT_SWING_MEMORY + 1.0)
	_check(tank.get_combo_attack(0) == first, "After a pause it is slow again")
	for left in get_nodes_in_group(&"enemies"):
		left.queue_free()
	await _wait(0.1)
	enemy = _dummy(tank, 5.0)
	RunPowers.clear_all()
	_check(tank.get_combo_attack(0) == tank.combo_attacks[0], "Without it the combo is back")
	enemy.queue_free()
	await _wait(0.6)
	enemy = _dummy(tank, PlayerTank.HEDGE_DISTANCE)
	RunPowers.set_level(0, &"root_hedge", 1)
	tank.on_finisher(tank.movement.get_forward())
	_check(await _wait(0.5, func() -> bool: return enemy.has_node(NodePath(RootBindEffect.NODE_NAME))) and enemy.health.current_health < 5000.0, "The hedge hurts and holds whoever stands in it")
	await _close()


func _test_stalker() -> void:
	print("--- Stalker")
	var stalker := await _open(PlayerForms.STALKER) as PlayerStalker
	var near := _dummy(stalker, 2.2)
	var far := _dummy(stalker, 4.6)
	var hits := _count_hits(far)
	RunPowers.set_level(0, &"second_thrust", 1)
	stalker.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	await _wait(0.8)
	_check(hits.size() == 1, "The second thrust reaches the enemy behind, once (%d)" % hits.size())
	near.queue_free()
	far.queue_free()
	RunPowers.clear_all()
	_check(stalker.charge_head_start() == 0.0, "Without a pole the vault is charged as always")
	RunPowers.set_level(0, &"planted_pole", 1)
	var aim := stalker.movement.get_forward()
	stalker.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 0.3, "aim_direction": aim}, true)
	_check(await _wait(1.2, func() -> bool: return stalker.charge_head_start() > 0.0), "The first vault plants a pole that readies the next")
	await _wait(0.5)
	stalker.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 0.3, "aim_direction": -aim}, true)
	await _wait(1.0)
	_check(stalker.charge_head_start() == 0.0, "The second vault uses it up and plants none")
	RunPowers.clear_all()
	RunPowers.set_level(0, &"evergreen", 1)
	stalker.grow_grove(stalker.global_position, 0)
	stalker.grow_grove(stalker.global_position, 0)
	await _wait(stalker.grove_time + 2.0)
	_check(current_scene.find_children("*", "BambooGrove", true, false).size() == 1, "An evergreen ring stays, and there is only one")
	await _close()


func _test_rose() -> void:
	print("--- Rose")
	var rose := await _open(PlayerForms.ROSE) as PlayerRose
	var full := rose.health.max_health
	RunPowers.set_level(0, &"third_petal", 1)
	await _wait(0.1)
	_check(rose.get_dash_pips().y == 3 and rose.health.max_health == full - 20.0, "Third Petal: three dashes for 20 max health")
	RunPowers.clear_all()
	await _wait(0.1)
	_check(rose.get_dash_pips().y == 2 and rose.health.max_health == full, "Both go back with it")
	var enemy := _dummy(rose, 2.0)
	RunPowers.set_level(0, &"self_bloom", 1)
	rose.plant_buds(enemy.hurtbox, 2)
	await _wait(0.4)
	_check(enemy.health.current_health == 5000.0, "Two buds wait")
	rose.plant_buds(enemy.hurtbox, 1)
	_check(await _wait(0.6, func() -> bool: return enemy.health.current_health < 5000.0) and RoseBudMark.find(enemy) == null, "Three bloom by themselves")
	RunPowers.clear_all()
	RunPowers.set_level(0, &"second_lance", 1)
	var hits := _count_hits(enemy)
	rose.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "aim_direction": rose.movement.get_forward()}, true)
	await _wait(1.4)
	_check(hits.size() >= 2, "The lance comes back through the same enemy (%d hits)" % hits.size())
	await _close()


func _test_doors() -> void:
	print("--- Doors")
	var run := RUN.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	run.room_pool = run.room_pool.duplicate() as FloorRoomPool
	run.room_pool.hideout_door_chance = 0.0
	run.room_pool.chamber_scene_path = ""
	root.add_child(run)
	current_scene = run
	await _wait(0.2)
	var count := func() -> int:
		return run.active_doors.filter(func(d: RoomExitDoor) -> bool: return d.reward_id == RunRewards.GRAFT).size()
	run.force_win_current_room()
	await _wait(0.1)
	_check(count.call() == 0, "No graft behind the doors of room 1")
	run.active_doors[0].door_chosen.emit(run.active_doors[0])
	await _wait(0.2)
	run.force_win_current_room()
	await _wait(0.1)
	_check(count.call() == 1, "One door of room 2 holds a graft")
	var door: RoomExitDoor = run.active_doors.filter(func(d: RoomExitDoor) -> bool: return d.reward_id == RunRewards.GRAFT)[0]
	door.door_chosen.emit(door)
	await _wait(0.2)
	run.force_win_current_room()
	await _wait(0.1)
	_check(count.call() == 0 and RunPowers.grafts_found == 1, "Once taken, no second one on this floor")
	var flow := (run.get_node(^"GameUI") as GameUIController).rewards
	flow.open_reward({"id": RunRewards.GRAFT, "min_level": 1})
	for i in 4:
		await process_frame
	flow.screen._guard = 0.0
	(flow.screen._cards_container.get_child(1) as Button).pressed.emit()
	for i in 4:
		await process_frame
	var owned := RunPowers.get_owned(0)
	_check(owned.size() == 1 and owned[0]["power"].is_graft() and not paused, "The choice gives the graft")
	current_scene = null
	run.queue_free()
	await _wait(0.1)
