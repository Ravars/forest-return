extends SceneTree
## Headless integration test suite for Quest 3: "The Broken Sluice" (Gardener Rescue)
## and the unlockable Overgrown Greenhouse (GARDEN) special run room on Floors 2-4.

const STORY_SAVE := "user://test_gardener_rescue.cfg"
const GARDEN_SAVE := "user://test_gardener_garden.cfg"
const HUB := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN := "res://scenes/rooms/floor1_run.tscn"
const FLOOR2_RUN := "res://scenes/rooms/floor2_run.tscn"
const GARDENER_RESCUE := "res://scenes/rooms/floor2_gardener_rescue.tscn"

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(120.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("GARDENER RESCUE: FAILED, still running after %d seconds" % seconds)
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
	print("=== Quest 3: Gardener Rescue & Overgrown Greenhouse Tests ===")
	await _test_story_cast_and_beats()
	await _test_hub_gardener_visibility()
	await _test_floor2_sluice_gating()
	await _test_gardener_rescue_room()
	await _test_overgrown_garden_room_and_deals()
	_cleanup_files()
	if _failures > 0:
		print("GARDENER RESCUE: FAILED (%d failures)" % _failures)
		quit(1)
		return
	print("GARDENER RESCUE: ALL PASSED")
	quit(0)


func _test_story_cast_and_beats() -> void:
	print("-- 1. Story cast, trigger gating & rewards --")
	_setup_clean()
	_check(StoryCast.has(&"gardener"), "StoryCast has &'gardener'")
	_check(StoryCast.name_of(&"gardener") == "Rat Gardener", "StoryCast name is 'Rat Gardener'")

	var b_missing := load("res://resources/story/hub_gardener_missing.tres") as StoryBeat
	var b_blocked := load("res://resources/story/f2_chasm_too_wide.tres") as StoryBeat
	var b_freed := load("res://resources/story/f2_gardener_freed.tres") as StoryBeat
	var b_rescued := load("res://resources/story/hub_gardener_rescued.tres") as StoryBeat
	_check(b_missing != null and b_blocked != null and b_freed != null and b_rescued != null, "All 4 Gardener beats load")

	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_gardener_missing does not fire before 3 Floor 2 rooms cleared")
	StoryState.record(StoryState.ROOMS_CLEARED, &"FL-02")
	StoryState.record(StoryState.ROOMS_CLEARED, &"FL-02")
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_gardener_missing does not fire at 2 Floor 2 rooms")
	StoryState.record(StoryState.ROOMS_CLEARED, &"FL-02")
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_gardener_missing waits for rat_door_open")
	StoryState.record(StoryState.RAT_DOOR_OPEN)
	_check(b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_gardener_missing fits at 3 Floor 2 rooms cleared and Rat Door open")

	var dir := StoryDirector.new()
	root.add_child(dir)
	dir._apply_side_effects(b_missing, true)
	_check(StoryState.count(StoryState.RAT_GARDENER_QUEST_ACTIVE) == 1, "hub_gardener_missing records rat_gardener_quest_active")

	dir._apply_side_effects(b_freed, true)
	_check(StoryState.count(StoryState.RAT_GARDENER_RESCUED) == 1, "f2_gardener_freed records rat_gardener_rescued")

	var seeds_before := HubGarden.seeds
	dir._apply_side_effects(b_rescued, true)
	_check(HubGarden.seeds == seeds_before + 10, "hub_gardener_rescued grants +10 Seeds")
	dir._apply_side_effects(b_rescued, true)
	_check(HubGarden.seeds == seeds_before + 10, "hub_gardener_rescued reward is idempotent")
	dir.queue_free()
	await _frames(2)


func _test_hub_gardener_visibility() -> void:
	print("-- 2. Hub Gardener visibility --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	var hub := await _open(HUB)
	var life := hub.get_node(^"HubLife") as HubLife
	var gardener := hub.find_child("Gardener", true, false) as RatNpc
	_check(gardener != null, "Hub has Rats/Gardener node")
	_check(not gardener.visible, "Gardener is hidden before rescue (empty base)")

	StoryState.record(StoryState.RAT_GARDENER_QUEST_ACTIVE)
	life.refresh_pup_and_pedestals()
	_check(not gardener.visible, "Gardener is hidden while quest active and not rescued")

	StoryState.record(StoryState.RAT_GARDENER_RESCUED)
	life.refresh_pup_and_pedestals()
	_check(gardener.visible, "Gardener returns to Hub once rescued")
	await _close(hub)


func _test_floor2_sluice_gating() -> void:
	print("-- 3. Floor 2 Broken Sluice gating --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	StoryState.record(StoryState.RAT_GARDENER_QUEST_ACTIVE)

	# Run Floor 2 as STALKER -> Broken Sluice guaranteed in Room 1 and enterable.
	PlayerForms.select(0, PlayerForms.STALKER)
	var run_stalker := await _open(FLOOR2_RUN)
	var mgr := run_stalker as RoomRunManager
	mgr.auto_change_scene_to_vent = false
	var loaded := await _until(func() -> bool: return mgr.current_room_index >= 1, 60)
	_check(loaded, "Floor 2 Room 1 loaded as Bamboo Stalker")
	_check(mgr.broken_sluice_door != null, "Broken Sluice spawns deterministically in Room 1 for Bamboo Stalker")
	_check(mgr.broken_sluice_door.required_form_id == PlayerForms.STALKER, "Broken Sluice requires PlayerForms.STALKER")
	_check(not mgr.can_offer_garden_door(), "Overgrown Garden door is NOT offered before Gardener is rescued")

	var entered_flag := [false]
	mgr.broken_sluice_entered.connect(func(_d: RoomExitDoor) -> void: entered_flag[0] = true)
	mgr.force_win_current_room()
	await _frames(4)
	if not entered_flag[0]:
		mgr.broken_sluice_door._try_choose_for_body(mgr.player)
	_check(entered_flag[0], "Bamboo Stalker can enter Broken Sluice door")
	await _close(run_stalker)

	# Run Floor 2 as TANK -> non-Stalker blocked by Broken Sluice.
	PlayerForms.select(0, PlayerForms.TANK)
	var run_tank := await _open(FLOOR2_RUN)
	var mgr2 := run_tank as RoomRunManager
	mgr2.auto_change_scene_to_vent = false
	await _until(func() -> bool: return mgr2.current_room_index >= 1, 60)
	if mgr2.broken_sluice_door == null:
		mgr2.load_next_random_room()
		await _until(func() -> bool: return mgr2.current_room_index >= 2, 60)
	_check(mgr2.broken_sluice_door != null, "Broken Sluice spawns by Room 2 for non-Stalker")
	mgr2.force_win_current_room()
	await _frames(4)
	var blocked_flag := [false]
	mgr2.broken_sluice_blocked.connect(func(_d: RoomExitDoor, _p: PlayerBase) -> void: blocked_flag[0] = true)
	mgr2.broken_sluice_door._try_choose_for_body(mgr2.player)
	_check(blocked_flag[0], "Non-Stalker (Tank) is blocked by Broken Sluice")
	await _close(run_tank)

	# Post-rescue -> Broken Sluice no longer spawns; GARDEN door available on Floor 2 (not Floor 1).
	StoryState.record(StoryState.RAT_GARDENER_RESCUED)
	PlayerForms.select(0, PlayerForms.STALKER)
	var run_f2_after := await _open(FLOOR2_RUN)
	var mgr3 := run_f2_after as RoomRunManager
	await _until(func() -> bool: return mgr3.current_room_index >= 1, 60)
	_check(mgr3.broken_sluice_door == null, "Broken Sluice does not spawn after Gardener is rescued")
	_check(mgr3.can_offer_garden_door(), "Overgrown Garden door can be offered on Floor 2 once rescued")
	await _close(run_f2_after)

	var run_f1 := await _open(FLOOR1_RUN)
	var mgr_f1 := run_f1 as RoomRunManager
	await _until(func() -> bool: return mgr_f1.current_room_index >= 1, 60)
	_check(not mgr_f1.can_offer_garden_door(), "Overgrown Garden door is NOT offered on Floor 1")
	await _close(run_f1)


func _test_gardener_rescue_room() -> void:
	print("-- 4. Gardener Rescue Room (3-hit Glass Clamp) --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.RAT_GARDENER_QUEST_ACTIVE)
	PlayerForms.select(0, PlayerForms.STALKER)

	var scene := await _open(GARDENER_RESCUE)
	scene.auto_change_scene_to_hub = false
	_check(scene.player != null and scene.player.stats.form_id == PlayerForms.STALKER, "Rescue room spawns Bamboo Stalker")
	_check(scene.barricade != null and scene.barricade.is_locked, "GlassClamp starts locked while enemies remain")

	scene.force_clear_enemies()
	await _frames(4)
	_check(not scene.barricade.is_locked, "GlassClamp unlocks when waves are cleared")

	scene.ui.story.screen_toggled.connect(func(open: bool) -> void:
		if open and scene.ui.story.screen != null:
			scene.ui.story.screen.finished.emit.call_deferred())

	var hit := HitData.create(15.0, HitData.HitStrength.MID, 4.0, Vector3.FORWARD, scene.player)
	for _i in 3:
		scene.barricade._on_hit(hit)
	await _until(func() -> bool: return scene.drop_chute.is_unlocked, 30)
	_check(scene.barricade.is_broken, "3 hits shatter GlassClamp")
	_check(StoryState.count(StoryState.RAT_GARDENER_RESCUED) >= 1, "Breaking GlassClamp records rat_gardener_rescued")
	_check(scene.drop_chute.is_unlocked, "DropChute unlocks after freeing Gardener")
	await _close(scene)


func _test_overgrown_garden_room_and_deals() -> void:
	print("-- 5. Overgrown Greenhouse Special Run Room & Deals --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.RAT_GARDENER_RESCUED)
	PlayerForms.select(0, PlayerForms.STALKER)

	var run_scene := await _open(FLOOR2_RUN)
	var mgr := run_scene as RoomRunManager
	await _until(func() -> bool: return mgr.current_room_index >= 1, 60)
	var index_before := mgr.current_room_index
	mgr.load_overgrown_garden_room()
	await _frames(6)
	_check(mgr.is_in_overgrown_garden, "RoomRunManager enters Overgrown Garden state")
	_check(mgr.current_room_index == index_before, "Overgrown Garden does not increment room index")
	_check(mgr.overgrown_garden_visits_this_floor == 1, "Overgrown Garden visit counter increments")
	_check(not mgr.can_offer_garden_door(), "Special rooms are capped at 1 visit per floor")

	var gardener := mgr.current_room_instance.find_child("Gardener", true, false) as RatNpc
	_check(gardener != null and gardener.service == RatNpc.Service.GARDEN, "Greenhouse room has Gardener with Service.GARDEN")

	var p := mgr.player
	RunPowers.seeds = 20
	p.health.current_health = maxf(1.0, p.health.max_health - 40.0)
	var hp_before := p.health.current_health
	var max_before := p.health.max_health
	var seeds_before := RunPowers.seeds

	var d_harvest := RatDeal.make(RatDeal.Kind.GARDEN_HARVEST, p)
	_check(d_harvest != null and d_harvest.price == 0 and d_harvest.seed_price == 0, "GARDEN_HARVEST is free")
	_check(d_harvest.take(p), "GARDEN_HARVEST executes cleanly")
	_check(RunPowers.seeds == seeds_before + RatDeal.GARDEN_HARVEST_SEEDS, "GARDEN_HARVEST grants +10 Seeds")
	_check(p.health.current_health > hp_before, "GARDEN_HARVEST heals player")

	var d_pollinate := RatDeal.make(RatDeal.Kind.GARDEN_POLLINATE, p)
	_check(d_pollinate != null and d_pollinate.seed_price == RatDeal.GARDEN_POLLINATE_SEEDS and d_pollinate.level >= 2, "GARDEN_POLLINATE costs 10 Seeds for a Level 2+ power")
	_check(d_pollinate.take(p), "GARDEN_POLLINATE executes cleanly")
	_check(RunPowers.level_of(0, d_pollinate.power.id) >= 2, "GARDEN_POLLINATE grants Level 2+ power")

	var d_taproot := RatDeal.make(RatDeal.Kind.GARDEN_TAPROOT, p)
	_check(d_taproot != null and d_taproot.price == 0, "GARDEN_TAPROOT is free")
	_check(d_taproot.take(p), "GARDEN_TAPROOT executes cleanly")
	_check(is_equal_approx(p.health.max_health, max_before + RatDeal.GARDEN_TAPROOT_HEALTH), "GARDEN_TAPROOT adds +15 Max HP")

	await _close(run_scene)
