extends SceneTree
## Headless integration test suite for Quest 2 (RatsComeHome_Plan Mission 3):
## "The Sealed Foundry" (Blacksmith Rescue) — charged-heavy Blast Bulkhead,
## updated story beats, FORGE door removed from runs, and the permanent Base Anvil
## (per-form weapon upgrades + Level 3 weapon traits).

const STORY_SAVE := "user://test_blacksmith_rescue.cfg"
const GARDEN_SAVE := "user://test_blacksmith_garden.cfg"
const HUB := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN := "res://scenes/rooms/floor1_run.tscn"
const BLACKSMITH_RESCUE := "res://scenes/rooms/floor1_blacksmith_rescue.tscn"

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(120.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("BLACKSMITH RESCUE: FAILED, still running after %d seconds" % seconds)
	_cleanup_files()
	quit(1)


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _until(test: Callable, limit: int) -> bool:
	for _i in limit:
		if test.call():
			return true
		await physics_frame
	return test.call()


func _open(path: String) -> Node:
	var scene := (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(6)
	return scene


func _close(scene: Node) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
	if current_scene == scene:
		current_scene = null
	await _frames(4)


func _setup_clean() -> void:
	StoryState.path = STORY_SAVE
	HubGarden.path = GARDEN_SAVE
	StoryState.reset()
	RunPowers.start_new_run()
	RunStats.clear()
	IntroState.replaying = false
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = true
	PlayerForms._selected[0] = &""


func _cleanup_files() -> void:
	paused = false
	for file: String in [STORY_SAVE, STORY_SAVE + ".broken", GARDEN_SAVE, GARDEN_SAVE + ".broken"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	StoryState.path = StoryState.DEFAULT_PATH
	HubGarden.path = HubGarden.DEFAULT_PATH
	PlayerForms.story_locks = false
	PlayerForms._selected[0] = &""


func _run() -> void:
	print("=== Quest 2: Sealed Foundry & Permanent Base Anvil Tests ===")
	await _test_story_cast_and_beats()
	await _test_hub_blacksmith_visibility_and_anvil_service()
	await _test_floor1_bulkhead_charged_heavy_and_no_forge_door()
	await _test_blacksmith_rescue_room()
	await _test_permanent_anvil_upgrades_and_traits()
	_cleanup_files()
	if _failures > 0:
		print("BLACKSMITH RESCUE: FAILED (%d failures)" % _failures)
		quit(1)
		return
	print("BLACKSMITH RESCUE: ALL PASSED")
	quit(0)


func _test_story_cast_and_beats() -> void:
	print("-- 1. Story cast, updated RatsComeHome beats, trigger gating & rewards --")
	_setup_clean()
	_check(StoryCast.has(&"blacksmith"), "StoryCast has &'blacksmith'")
	_check(StoryCast.name_of(&"blacksmith") == "Rat Blacksmith", "StoryCast name is 'Rat Blacksmith'")

	var b_missing := load("res://resources/story/hub_blacksmith_missing.tres") as StoryBeat
	var b_blocked := load("res://resources/story/f1_bulkhead_too_thick.tres") as StoryBeat
	var b_freed := load("res://resources/story/f1_blacksmith_freed.tres") as StoryBeat
	var b_rescued := load("res://resources/story/hub_blacksmith_rescued.tres") as StoryBeat
	_check(b_missing != null and b_blocked != null and b_freed != null and b_rescued != null, "All 4 Blacksmith beats load")
	_check(b_missing.script_text.contains("Long Sweep"), "hub_blacksmith_missing uses updated RatsComeHome dialogue")
	_check(b_freed.script_text.contains("build an anvil"), "f1_blacksmith_freed mentions building an anvil in the base")
	_check(b_rescued.script_text.contains("hinges"), "hub_blacksmith_rescued hints at the Root Door hinges mystery")

	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing does not fire on fresh save")
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing waits for rat_door_open")
	StoryState.record(StoryState.RAT_DOOR_OPEN)
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing waits for hub_pup_rescued beat")
	StoryState.mark_told(&"hub_pup_rescued")
	_check(b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing fits once Harvester beaten and Rat Door open")

	var dir := StoryDirector.new()
	root.add_child(dir)
	dir._apply_side_effects(b_missing, true)
	_check(StoryState.count(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE) == 1, "hub_blacksmith_missing records rat_blacksmith_quest_active")

	dir._apply_side_effects(b_freed, true)
	_check(StoryState.count(StoryState.RAT_BLACKSMITH_RESCUED) == 1, "f1_blacksmith_freed records rat_blacksmith_rescued")

	var scrap_before := HubGarden.scrap
	dir._apply_side_effects(b_rescued, true)
	_check(HubGarden.scrap == scrap_before + 40, "hub_blacksmith_rescued grants +40 Scrap")
	dir._apply_side_effects(b_rescued, true)
	_check(HubGarden.scrap == scrap_before + 40, "hub_blacksmith_rescued reward is idempotent")
	dir.queue_free()
	await _frames(2)


func _test_hub_blacksmith_visibility_and_anvil_service() -> void:
	print("-- 2. Hub Blacksmith visibility & Anvil service activation --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	var hub := await _open(HUB)
	var life := hub.get_node(^"HubLife") as HubLife
	var smith := hub.find_child("Blacksmith", true, false) as RatNpc
	_check(smith != null, "Hub has Rats/Blacksmith node")
	_check(not smith.visible, "Blacksmith is hidden before rescue (empty base)")
	_check(smith.service == RatNpc.Service.NONE, "Blacksmith has no Anvil service before rescue")

	StoryState.record(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE)
	life.refresh_pup_and_pedestals()
	_check(not smith.visible, "Blacksmith is hidden while quest active and not rescued")
	_check(smith.service == RatNpc.Service.NONE, "Blacksmith has no Anvil service while missing")

	StoryState.record(StoryState.RAT_BLACKSMITH_RESCUED)
	life.refresh_pup_and_pedestals()
	_check(smith.visible, "Blacksmith returns to Hub once rescued")
	_check(smith.service == RatNpc.Service.ANVIL, "Blacksmith activates permanent Service.ANVIL once rescued")
	_check(smith.is_in_group(RatNpc.SERVICE_GROUP), "Rescued Blacksmith joins RatNpc.SERVICE_GROUP")
	await _close(hub)


func _test_floor1_bulkhead_charged_heavy_and_no_forge_door() -> void:
	print("-- 3. Floor 1 Blast Bulkhead (charged heavy break) & no FORGE door in runs --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	StoryState.record(StoryState.RAT_PUP_RESCUED)
	StoryState.record(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE)

	# Run as TANK -> Blast Bulkhead spawns in Room 1, requires fully charged heavy to break!
	PlayerForms.select(0, PlayerForms.TANK)
	var run_tank := await _open(FLOOR1_RUN)
	var mgr := run_tank as RoomRunManager
	mgr.auto_change_scene_to_vent = false
	var loaded := await _until(func() -> bool: return mgr.current_room_index >= 1, 60)
	_check(loaded, "Floor 1 Room 1 loaded as Tank")
	_check(mgr.blast_bulkhead_door != null, "Blast Bulkhead spawns deterministically in Room 1 for Tank")
	_check(mgr.blast_bulkhead_door.requires_charged_heavy_break, "Blast Bulkhead requires charged heavy break")
	_check(not mgr.blast_bulkhead_door.is_plate_broken, "Blast Bulkhead plate starts intact")

	var blocked_tank := [false]
	var shattered_flag := [false]
	var entered_flag := [false]
	mgr.blast_bulkhead_blocked.connect(func(_d: RoomExitDoor, _p: PlayerBase) -> void: blocked_tank[0] = true)
	mgr.blast_bulkhead_door.bulkhead_shattered.connect(func(_d: RoomExitDoor) -> void: shattered_flag[0] = true)
	mgr.blast_bulkhead_entered.connect(func(_d: RoomExitDoor) -> void: entered_flag[0] = true)

	mgr.force_win_current_room()
	await _frames(4)

	# Walking in before smashing is blocked.
	mgr.blast_bulkhead_door._try_choose_for_body(mgr.player)
	_check(blocked_tank[0] and not entered_flag[0], "Tank walking into intact Blast Bulkhead is blocked until smashed")

	# Uncharged heavy / light hit rings and leaves a dent without shattering.
	var light_hit := HitData.create(20.0, HitData.HitStrength.HEAVY, 4.0, Vector3.FORWARD, mgr.player)
	light_hit.is_fully_charged = false
	mgr.blast_bulkhead_door._on_bulkhead_hit(light_hit)
	_check(mgr.blast_bulkhead_door.bulkhead_dents == 1 and not mgr.blast_bulkhead_door.is_plate_broken, "Uncharged hit rings and dents without breaking plate")

	# Fully charged heavy shatters the plate!
	var charged_hit := HitData.create(60.0, HitData.HitStrength.HEAVY, 8.0, Vector3.FORWARD, mgr.player, 60.0, true)
	charged_hit.is_fully_charged = true
	mgr.blast_bulkhead_door._on_bulkhead_hit(charged_hit)
	_check(shattered_flag[0] and mgr.blast_bulkhead_door.is_plate_broken, "Tank fully charged heavy shatters Blast Bulkhead plate")

	# Now walking in enters the Sealed Foundry!
	mgr.blast_bulkhead_door._try_choose_for_body(mgr.player)
	_check(entered_flag[0], "Tank enters Sealed Foundry after shattering Blast Bulkhead")
	await _close(run_tank)

	# Run as STALKER -> non-Tank cannot break or enter Blast Bulkhead.
	PlayerForms.select(0, PlayerForms.STALKER)
	var run_stalker := await _open(FLOOR1_RUN)
	var mgr2 := run_stalker as RoomRunManager
	mgr2.auto_change_scene_to_vent = false
	await _until(func() -> bool: return mgr2.current_room_index >= 1, 60)
	if mgr2.blast_bulkhead_door == null:
		mgr2.load_next_random_room()
		await _until(func() -> bool: return mgr2.current_room_index >= 2, 60)
	_check(mgr2.blast_bulkhead_door != null, "Blast Bulkhead spawns by Room 2 for non-Tank")
	mgr2.force_win_current_room()
	await _frames(4)
	var blocked_stalker := [false]
	mgr2.blast_bulkhead_blocked.connect(func(_d: RoomExitDoor, _p: PlayerBase) -> void: blocked_stalker[0] = true)
	var stalker_hit := HitData.create(30.0, HitData.HitStrength.HEAVY, 4.0, Vector3.FORWARD, mgr2.player)
	stalker_hit.is_fully_charged = true
	mgr2.blast_bulkhead_door._on_bulkhead_hit(stalker_hit)
	_check(blocked_stalker[0] and not mgr2.blast_bulkhead_door.is_plate_broken, "Non-Tank (Stalker) cannot break Blast Bulkhead")
	await _close(run_stalker)

	# Post-rescue -> Blast Bulkhead gone AND FORGE door does NOT appear in runs!
	StoryState.record(StoryState.RAT_BLACKSMITH_RESCUED)
	PlayerForms.select(0, PlayerForms.TANK)
	var run_after := await _open(FLOOR1_RUN)
	var mgr3 := run_after as RoomRunManager
	await _until(func() -> bool: return mgr3.current_room_index >= 1, 60)
	_check(mgr3.blast_bulkhead_door == null, "Blast Bulkhead does not spawn after Blacksmith is rescued")
	_check(not mgr3.can_offer_forge_door(), "FORGE door leaves runs once Blacksmith moves to Base Anvil")
	await _close(run_after)


func _test_blacksmith_rescue_room() -> void:
	print("-- 4. Blacksmith Rescue Room (heavy one-shot Iron Clamp) --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE)
	PlayerForms.select(0, PlayerForms.TANK)

	var scene := await _open(BLACKSMITH_RESCUE)
	scene.auto_change_scene_to_hub = false
	_check(scene.player != null and scene.player.stats.form_id == PlayerForms.TANK, "Rescue room spawns The Tank")
	_check(scene.barricade != null and scene.barricade.heavy_hits_one_shot, "IronClamp has heavy_hits_one_shot enabled")
	_check(scene.barricade.is_locked, "IronClamp starts locked while enemies remain")

	scene.force_clear_enemies()
	await _frames(4)
	_check(not scene.barricade.is_locked, "IronClamp unlocks when waves are cleared")

	scene.ui.story.screen_toggled.connect(func(open: bool) -> void:
		if open and scene.ui.story.screen != null:
			scene.ui.story.screen.finished.emit.call_deferred())

	var heavy_hit := HitData.create(40.0, HitData.HitStrength.HEAVY, 6.0, Vector3.FORWARD, scene.player, 40.0, true)
	scene.barricade._on_hit(heavy_hit)
	await _until(func() -> bool: return scene.drop_chute.is_unlocked, 30)
	_check(scene.barricade.is_broken, "1 Heavy Attack shatters IronClamp immediately")
	_check(StoryState.count(StoryState.RAT_BLACKSMITH_RESCUED) >= 1, "Breaking IronClamp records rat_blacksmith_rescued")
	_check(scene.drop_chute.is_unlocked, "DropChute unlocks after freeing Blacksmith")
	await _close(scene)


func _test_permanent_anvil_upgrades_and_traits() -> void:
	print("-- 5. Permanent Base Anvil upgrades, persistence & Level 3 weapon traits --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.RAT_BLACKSMITH_RESCUED)
	RunPowers.scrap = 0 # Run scrap is 0 in Base — Anvil MUST pay from HubGarden.scrap!
	HubGarden.scrap = 400
	HubGarden.save()

	var hub := await _open(HUB)
	var tank := PlayerForms.swap(CoopPlayerSpawner.find_player_by_index(hub, 0), PlayerForms.TANK)
	await _frames(2)

	# Level 1 Tank upgrade: 60 home scrap, no boss needed.
	var d_tank_1 := RatDeal.make(RatDeal.Kind.ANVIL_TANK, tank)
	_check(d_tank_1 != null and d_tank_1.uses_home_purse and d_tank_1.price == 60, "Anvil Level 1 Tank costs 60 home scrap")
	_check(d_tank_1.blocked_reason(tank) == "", "Anvil Level 1 Tank is available with 400 home scrap and 0 run scrap")
	_check(d_tank_1.take(tank), "Anvil Level 1 Tank purchase succeeds")
	_check(HubGarden.scrap == 340 and HubGarden.weapon_level(PlayerForms.TANK) == 1, "Deducts 60 home scrap and sets Tank weapon to Level 1")
	_check(is_equal_approx(tank.damage_bonus(), 1.06), "Tank damage_bonus() is +6% at Level 1")

	# Level 2 Tank upgrade: blocked until Harvester beaten.
	var d_tank_2 := RatDeal.make(RatDeal.Kind.ANVIL_TANK, tank)
	_check(d_tank_2 != null and d_tank_2.price == 120, "Anvil Level 2 Tank costs 120 home scrap")
	_check(d_tank_2.blocked_reason(tank) == "BEAT THE HARVESTER", "Level 2 requires Harvester beaten")
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	_check(d_tank_2.take(tank), "Anvil Level 2 Tank succeeds once Harvester beaten")
	_check(HubGarden.scrap == 220 and HubGarden.weapon_level(PlayerForms.TANK) == 2, "Deducts 120 home scrap and sets Tank weapon to Level 2")
	_check(is_equal_approx(tank.damage_bonus(), 1.12), "Tank damage_bonus() is +12% at Level 2")

	# Level 3 Tank upgrade: blocked until Centipede beaten.
	var d_tank_3 := RatDeal.make(RatDeal.Kind.ANVIL_TANK, tank)
	_check(d_tank_3 != null and d_tank_3.price == 200, "Anvil Level 3 Tank costs 200 home scrap")
	_check(d_tank_3.blocked_reason(tank) == "BEAT THE CENTIPEDE", "Level 3 requires Conduit-Centipede beaten")
	StoryState.record(StoryState.BOSS_BEATEN, &"conduit_centipede")
	_check(d_tank_3.take(tank), "Anvil Level 3 Tank succeeds once Centipede beaten")
	_check(HubGarden.scrap == 20 and HubGarden.weapon_level(PlayerForms.TANK) == 3, "Deducts 200 home scrap and sets Tank weapon to Level 3")
	_check(is_equal_approx(tank.damage_bonus(), 1.18), "Tank damage_bonus() is +18% at Level 3")
	_check(RatDeal.make(RatDeal.Kind.ANVIL_TANK, tank) == null, "Maxed Level 3 Tank no longer offers upgrade")

	# Persistence check: reload HubGarden from disk!
	HubGarden.load_save()
	_check(HubGarden.weapon_level(PlayerForms.TANK) == 3 and HubGarden.scrap == 20, "Weapon upgrade and remaining scrap persist atomically across save reload")

	# Per-form isolation: Stalker is still Level 0 (+0% damage).
	var stalker := PlayerForms.swap(tank, PlayerForms.STALKER) as PlayerStalker
	await _frames(2)
	_check(is_equal_approx(stalker.damage_bonus(), 1.0), "Stalker damage_bonus() is unaffected by Tank upgrade")
	_check(stalker.joints == 0, "Level 0 Stalker starts with 0 lit joints")

	# Upgrade Stalker to Level 3 -> starting joint trait!
	HubGarden.scrap = 380
	for _i in 3:
		_check(HubGarden.upgrade_weapon(PlayerForms.STALKER), "Stalker weapon upgrades to Level %d" % (_i + 1))
	stalker.grant_starting_joint_if_upgraded()
	_check(stalker.joints == 1, "Level 3 Stalker trait lights 1 bamboo joint on room start")

	# Upgrade Rose to Level 3 -> bloom radius 2.6 -> 3.2!
	var rose := PlayerForms.swap(stalker, PlayerForms.ROSE) as PlayerRose
	await _frames(2)
	_check(is_equal_approx(rose.effective_bloom_radius(), 2.6), "Level 0 Rose bloom radius is 2.6 m")
	HubGarden.scrap = 380
	for _i in 3:
		_check(HubGarden.upgrade_weapon(PlayerForms.ROSE), "Rose weapon upgrades to Level %d" % (_i + 1))
	_check(is_equal_approx(rose.effective_bloom_radius(), 3.2), "Level 3 Rose trait increases full bloom radius to 3.2 m")

	await _close(hub)
