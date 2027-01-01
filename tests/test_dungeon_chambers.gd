extends SceneTree
## The Sorting Annex: its door, zones that wake on their own, fuses and gate, the two secrets, the clue, two players.
## Parts can run alone: -- part=rules|walk|fence|coop

const RUN := preload("res://scenes/rooms/floor1_run.tscn")
const PARTS: Array[String] = ["rules", "walk", "fence", "coop"]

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


func _run_tests() -> void:
	seed(3)
	StoryState.path = "user://test_dungeon_story.cfg"
	StoryState.reset()
	var parts := PARTS.duplicate()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			parts = [arg.trim_prefix("part=")]
	for part: String in parts:
		print("--- ", part)
		await call(StringName("_test_" + part))
		if _run != null:
			_run.queue_free()
			_run = null
			await _wait(0.1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StoryState.path))
	_check(_checks >= 8 * parts.size(), "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _start(form: StringName, in_annex: bool = true) -> void:
	PlayerForms.select(0, form)
	_run = RUN.instantiate() as RoomRunManager
	_run.auto_change_scene_to_boss = false
	_run.room_pool = _run.room_pool.duplicate() as FloorRoomPool
	_run.room_pool.hideout_door_chance = 0.0
	root.add_child(_run)
	current_scene = _run
	await _wait(0.2)
	if in_annex:
		_run.load_chamber_room()
		await _wait(0.2)
		_run.player.hurtbox.ignores_hits = true


func _go(at: Vector3, who: PlayerBase = null) -> void:
	var player := who if who != null else _run.player
	player.global_position = at + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	await _wait(0.1)


func _hit(box: Hurtbox3D, charged: bool = false, from: Node3D = null) -> void:
	var hit := HitData.create(5.0, HitData.HitStrength.HEAVY, 1.0, Vector3.FORWARD, from if from != null else _run.player)
	hit.is_fully_charged = charged
	box.receive_hit(hit)


## Waits until every robot of the zone has landed, then beats them.
func _beat(zone: DungeonZone) -> void:
	await _wait(6.0, func() -> bool: return zone._spawner.get_active_drop_count() == 0)
	zone.force_beat()
	await _wait(0.1)


func _chamber_doors() -> Array:
	return _run.active_doors.filter(func(d: RoomExitDoor) -> bool: return d.destination == RoomExitDoor.DoorDestination.DUNGEON_CHAMBER)


func _test_rules() -> void:
	await _start(PlayerForms.TANK, false)
	_run.room_pool.chamber_door_chance = 0.0
	_check(_run.can_offer_chamber_door(), "The annex can be offered after room 1")
	_run.force_win_current_room()
	await _wait(0.1)
	_check(_chamber_doors().is_empty(), "With no luck, room 1 has no door to it")
	_run.active_doors[0].door_chosen.emit(_run.active_doors[0])
	await _wait(0.2)
	_run.force_win_current_room()
	await _wait(0.1)
	var doors := _chamber_doors()
	_check(doors.size() == 1, "After room 2 it is certain")
	var plain := _run.active_doors.filter(func(d: RoomExitDoor) -> bool: return d.destination == RoomExitDoor.DoorDestination.COMBAT_ROOM)
	_check(not plain.is_empty(), "A plain door stays beside it")
	var door := doors[0] as RoomExitDoor
	_check(RunRewards.is_power(door.reward_id) and door.danger_id == &"", "It promises a power and is no danger door")
	_check(not _run.can_offer_chamber_door(), "It is offered only once")
	var reward := door.reward_id
	door.door_chosen.emit(door)
	await _wait(0.2)
	_check(_run.chamber != null and _run.current_room_index == 3, "Behind it is the annex, as room 3")
	_check(_run.room_reward == reward and _run.get_reward_level() == RoomDanger.REWARD_LEVEL, "It pays the power of its door, level 2 or more")
	_check(not _run.active_doors.is_empty() and _run.active_doors.all(func(d: RoomExitDoor) -> bool: return not d.is_unlocked), "Its exits are shut")
	var scrap := RunPowers.scrap
	_run.force_win_current_room()
	await _wait(0.1)
	_check(_run.is_room_cleared() and _run.active_doors.all(func(d: RoomExitDoor) -> bool: return d.is_unlocked), "Winning it opens them")
	_check(RunPowers.scrap - scrap >= RoomRunManager.ROOM_CLEAR_SCRAP + RoomRunManager.CHAMBER_SCRAP, "With more scrap than a plain room")
	_check(_run.active_cage == null and _chamber_doors().is_empty(), "No cage and no second annex")
	_run.active_doors[0].door_chosen.emit(_run.active_doors[0])
	await _wait(0.2)
	_check(_run.chamber == null and _run.current_room_index == 4 and _run.wave_director.total_waves > 0, "The run goes on with a plain room 4")


	_run.queue_free()
	await _wait(0.1)
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	await _start(PlayerForms.SPROUT, false)
	_check(_run.narrow_vent_door != null and not _run.can_offer_chamber_door(), "Beside the door to a trapped rat there is no annex door")
	_run.load_chamber_room()
	await _wait(0.1)
	var clue := _run.chamber.get_node(^"Clue") as Node3D
	var vent := _run.narrow_vent_door
	_check(vent != null and vent.global_position.distance_to(clue.global_position) > 3.5, "In the annex that door stands clear of the clue")
	_check(vent != null and _run.active_doors.all(func(d: RoomExitDoor) -> bool: return d.global_position.distance_to(vent.global_position) > 3.0), "And clear of the exits")
	StoryState.reset()


func _test_walk() -> void:
	await _start(PlayerForms.TANK)
	var chamber := _run.chamber
	var bay := chamber.get_zone(&"bay")
	var plants := chamber.get_zone(&"plants")
	var scrap_wing := chamber.get_zone(&"scrap")
	var office := chamber.get_zone(&"office")
	_check(chamber.zones.all(func(z: DungeonZone) -> bool: return z.phase == DungeonZone.Phase.ASLEEP) and chamber.get_alive_count() == 0, "Everything sleeps when the players arrive")
	await _go(Vector3(0, 0, 9))
	_check(bay.phase == DungeonZone.Phase.FIGHTING and plants.phase == DungeonZone.Phase.ASLEEP and office.phase == DungeonZone.Phase.ASLEEP, "Walking in wakes the bay only")
	var count := bay.get_alive_count()
	_check(count >= 2 and count <= 4, "It has 2 to 4 robots (%d)" % count)
	await _wait(6.0, func() -> bool: return bay._spawner.get_active_drop_count() == 0)
	_check(_run.active_enemies.size() == count and _run.get_alive_enemy_count() == count, "The run manager counts them")
	await _beat(bay)
	_check(bay.phase == DungeonZone.Phase.BEATEN and not _run.is_room_cleared(), "Beating the bay does not end the room")
	await _go(Vector3(-16, 0, 2))
	_check(plants.phase == DungeonZone.Phase.FIGHTING, "The plant wing wakes when somebody walks in")
	var fuse := chamber.fuses.filter(func(f: DungeonFuse) -> bool: return f.zone_id == &"plants")[0] as DungeonFuse
	for i in 3:
		_hit(fuse._hurtbox)
	_check(not fuse.is_broken, "Its fuse holds while robots are there")
	await _beat(plants)
	_hit(fuse._hurtbox)
	_check(not fuse.is_broken, "One hit is not enough")
	_hit(fuse._hurtbox)
	_check(fuse.is_broken and not chamber.gate.is_open and chamber.objective.contains("1 / 2"), "Two are; the gate waits for the other fuse (%s)" % chamber.objective)
	var wall := chamber.get_node(^"CrackedWall") as DungeonCrackedWall
	_hit(wall._hurtbox)
	_check(not wall.is_shattered, "A light blow does not break the cracked wall")
	var scrap := RunPowers.scrap
	_hit(wall._hurtbox, true)
	_check(wall.is_shattered and RunPowers.scrap - scrap >= wall.scrap, "The Tank's charged heavy does, and there is scrap behind it")
	await _go(Vector3(16, 0, 2))
	await _beat(scrap_wing)
	var second := chamber.fuses.filter(func(f: DungeonFuse) -> bool: return f.zone_id == &"scrap")[0] as DungeonFuse
	_hit(second._hurtbox)
	_hit(second._hurtbox)
	await _wait(0.1)
	_check(chamber.gate.is_open and chamber.gate.collision_layer == 0, "The second fuse opens the gate")
	await _go(Vector3(0, 0, -3))
	_run.player.input_controller.use_simulated_input = true
	_run.player.input_controller.set_simulated_move(Vector3.FORWARD)
	_check(await _wait(4.0, func() -> bool: return office.phase == DungeonZone.Phase.FIGHTING), "The Tank fits through the gate and wakes the office (z %.1f)" % _run.player.global_position.z)
	_run.player.input_controller.use_simulated_input = false
	var clue := chamber.get_node(^"Clue") as DungeonClue
	_check(not clue._prompt.enabled and chamber.objective.is_empty(), "The clue waits for the end of the fight")
	await _beat(office)
	_check(_run.is_room_cleared() and clue._prompt.enabled, "Beating the office ends the room and the clue can be read")
	var seeds := RunPowers.seeds
	await _go(clue.global_position + Vector3(0, 0, 1.6))
	_run.player.input_controller.interact_pressed.emit()
	_check(clue.is_found and RunPowers.seeds == seeds + clue.seeds and StoryState.count(StoryState.CLUE_PLANTS_INSIDE) == 1, "Looking inside frees the plant, and the story remembers it")
	_check(not _run.player.input_controller.interact_ready, "The button is free again afterwards")


## Each kind is put right behind the line with the player on the other side, so it wants to cross.
func _test_fence() -> void:
	await _start(PlayerForms.TANK)
	var chamber := _run.chamber
	for zone in chamber.zones:
		zone.can_wake = false
	var kinds: Dictionary = {}
	for zone in chamber.zones:
		for wave in zone.fights:
			for entry in wave.entries:
				kinds[entry.enemy_scene] = true
	var zone := chamber.get_zone(&"scrap")
	var left := 0
	for scene: PackedScene in kinds:
		var free := await _chase(scene, zone, false)
		var kept := await _chase(scene, zone, true)
		left += 1 if free < 9.5 else 0
		_check(kept > 9.7, "%s stays in its wing (gets to x %.1f, without the line to %.1f)" % [scene.resource_path.get_file().get_basename(), kept, free])
	_check(left >= 4, "Without the line, %d kinds would have left" % left)
	_check(kinds.size() >= 7, "Every robot of the annex was tried (%d kinds)" % kinds.size())


## How far towards the player a robot gets in some seconds. The line is at x 10.
func _chase(scene: PackedScene, zone: DungeonZone, fenced: bool) -> float:
	await _go(Vector3(4.0, 0, 2))
	var enemy := scene.instantiate() as EnemyBase
	zone.get_parent().get_parent().add_child(enemy)
	enemy.global_position = Vector3(12.5, 0.05, 2)
	if fenced:
		zone._on_landed(enemy)
	enemy.sensor.set_target(_run.player, true)
	var nearest := 99.0
	for i in 300:
		await physics_frame
		nearest = minf(nearest, enemy.global_position.x)
	enemy.queue_free()
	zone._alive.clear()
	await _wait(0.05)
	return nearest


func _test_coop() -> void:
	await _start(PlayerForms.SPROUT)
	var chamber := _run.chamber
	var office := chamber.get_zone(&"office")
	var grate := chamber.get_node(^"CrawlGrate") as DungeonCrawlGrate
	var second := load("res://scenes/player/tank/player_tank.tscn").instantiate() as PlayerBase
	second.player_index = 1
	_run.add_child(second)
	second.hurtbox.ignores_hits = true
	await _go(Vector3(3, 0, 14), second)
	_check(CoopPlayerSpawner.get_all_players(_run).size() == 2, "Two players are in the room")
	await _go(Vector3(-4.75, 0, -2.6), second)
	second.input_controller.interact_pressed.emit()
	await _wait(0.8)
	_check(second.global_position.z > -4.0 and office.phase == DungeonZone.Phase.ASLEEP, "The Tank does not fit into the grate")
	await _beat(chamber.get_zone(&"bay"))
	await _go(Vector3(-4.75, 0, -2.6))
	_check(_run.player.input_controller.interact_ready, "The grate offers itself to the Sprout")
	_run.player.input_controller.interact_pressed.emit()
	await _wait(0.9)
	_check(_run.player.visible and office.contains(_run.player.global_position), "The Sprout comes out in the office (%s)" % _run.player.global_position)
	_check(office.phase == DungeonZone.Phase.FIGHTING and chamber.gate.is_open, "That wakes it and opens the gate for the other player")
	await _go(Vector3(16, 0, 2), second)
	var scrap_wing := chamber.get_zone(&"scrap")
	_check(scrap_wing.phase == DungeonZone.Phase.FIGHTING, "The second player wakes zones too")
	await _beat(office)
	_check(not _run.is_room_cleared() and chamber.objective.contains("SCRAP WING"), "The exits wait while robots are left elsewhere (%s)" % chamber.objective)
	second.hurtbox.ignores_hits = false
	second.health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))
	await _wait(0.2)
	_check(second.health.is_dead, "The second player falls")
	await _beat(scrap_wing)
	_check(_run.is_room_cleared() and not second.health.is_dead, "The last zone ends the room and brings the fallen player back")
	_check(chamber.get_zone(&"plants").phase == DungeonZone.Phase.ASLEEP, "The wing nobody saw stays asleep")
	await _go(Vector3(-16, 0, 2), second)
	_check(chamber.get_alive_count() == 0, "And it does not wake any more")
