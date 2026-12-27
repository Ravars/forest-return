extends SceneTree
## Headless integration test suite for Quest 2: "The Sealed Foundry" (Blacksmith Rescue)
## and the unlockable Field Forge (FORGE) special run room.

const STORY_SAVE := "user://test_blacksmith_rescue.cfg"
const GARDEN_SAVE := "user://test_blacksmith_garden.cfg"
const HUB := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN := "res://scenes/rooms/floor1_run.tscn"
const BLACKSMITH_RESCUE := "res://scenes/rooms/floor1_blacksmith_rescue.tscn"
const FIELD_FORGE := "res://scenes/rooms/floor1/room_special_field_forge.tscn"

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
	print("=== Quest 2: Blacksmith Rescue & Field Forge Tests ===")
	await _test_story_cast_and_beats()
	await _test_hub_blacksmith_visibility()
	await _test_floor1_bulkhead_gating()
	await _test_blacksmith_rescue_room()
	await _test_field_forge_room_and_deals()
	_cleanup_files()
	if _failures > 0:
		print("BLACKSMITH RESCUE: FAILED (%d failures)" % _failures)
		quit(1)
		return
	print("BLACKSMITH RESCUE: ALL PASSED")
	quit(0)


func _test_story_cast_and_beats() -> void:
	print("-- 1. Story cast, trigger gating & rewards --")
	_setup_clean()
	_check(StoryCast.has(&"blacksmith"), "StoryCast has &'blacksmith'")
	_check(StoryCast.name_of(&"blacksmith") == "Rat Blacksmith", "StoryCast name is 'Rat Blacksmith'")

	var b_missing := load("res://resources/story/hub_blacksmith_missing.tres") as StoryBeat
	var b_blocked := load("res://resources/story/f1_bulkhead_too_thick.tres") as StoryBeat
	var b_freed := load("res://resources/story/f1_blacksmith_freed.tres") as StoryBeat
	var b_rescued := load("res://resources/story/hub_blacksmith_rescued.tres") as StoryBeat
	_check(b_missing != null and b_blocked != null and b_freed != null and b_rescued != null, "All 4 Blacksmith beats load")

	# Not ready before Harvester beaten + Pup rescued + hub_pup_rescued told.
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing does not fire on fresh save")
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing waits for rat_pup_rescued")
	StoryState.record(StoryState.RAT_PUP_RESCUED)
	_check(not b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing waits for hub_pup_rescued beat")
	StoryState.mark_told(&"hub_pup_rescued")
	_check(b_missing.fits(StoryBeat.Moment.HUB, &""), "hub_blacksmith_missing fits once Harvester beaten and Pup rescued")

	# Verify side effects via StoryDirector._apply_side_effects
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


func _test_hub_blacksmith_visibility() -> void:
	print("-- 2. Hub Blacksmith visibility --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	var hub := await _open(HUB)
	var life := hub.get_node(^"HubLife") as HubLife
	var smith := hub.get_node_or_null(^"Rats/Blacksmith") as RatNpc
	_check(smith != null, "Hub has Rats/Blacksmith node")
	_check(smith.visible, "Blacksmith is visible before quest starts")

	StoryState.record(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE)
	life.refresh_pup_and_pedestals()
	_check(not smith.visible, "Blacksmith is hidden while quest active and not rescued")

	StoryState.record(StoryState.RAT_BLACKSMITH_RESCUED)
	life.refresh_pup_and_pedestals()
	_check(smith.visible, "Blacksmith returns to Hub once rescued")
	await _close(hub)


func _test_floor1_bulkhead_gating() -> void:
	print("-- 3. Floor 1 Blast Bulkhead gating --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.BOSS_BEATEN, &"harvester")
	StoryState.record(StoryState.RAT_PUP_RESCUED)
	StoryState.record(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE)

	# Run as TANK -> Blast Bulkhead guaranteed in Room 1 and enterable.
	PlayerForms.select(0, PlayerForms.TANK)
	var run_tank := await _open(FLOOR1_RUN)
	var mgr := run_tank as RoomRunManager
	mgr.auto_change_scene_to_vent = false
	var loaded := await _until(func() -> bool: return mgr.current_room_index >= 1, 60)
	_check(loaded, "Floor 1 Room 1 loaded as Tank")
	_check(mgr.blast_bulkhead_door != null, "Blast Bulkhead spawns deterministically in Room 1 for Tank")
	_check(mgr.blast_bulkhead_door.required_form_id == PlayerForms.TANK, "Blast Bulkhead requires PlayerForms.TANK")
	_check(not mgr.can_offer_forge_door(), "Field Forge door is NOT offered before Blacksmith is rescued")

	var entered_flag := [false]
	mgr.blast_bulkhead_entered.connect(func(_d: RoomExitDoor) -> void: entered_flag[0] = true)
	mgr.force_win_current_room()
	await _frames(4)
	if not entered_flag[0]:
		mgr.blast_bulkhead_door._try_choose_for_body(mgr.player)
	_check(entered_flag[0], "Tank can enter Blast Bulkhead door (form=%s unlocked=%s chosen=%s cleared=%s)" % [
		str(mgr.player.stats.form_id) if mgr.player != null and mgr.player.stats != null else "null",
		str(mgr.blast_bulkhead_door.is_unlocked),
		str(mgr.blast_bulkhead_door._chosen),
		str(mgr._is_room_cleared),
	])
	await _close(run_tank)

	# Run as STALKER -> non-Tank blocked by Blast Bulkhead.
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
	var blocked_flag := [false]
	mgr2.blast_bulkhead_blocked.connect(func(_d: RoomExitDoor, _p: PlayerBase) -> void: blocked_flag[0] = true)
	mgr2.blast_bulkhead_door._try_choose_for_body(mgr2.player)
	_check(blocked_flag[0], "Non-Tank (Stalker) is blocked by Blast Bulkhead")
	await _close(run_stalker)

	# Post-rescue -> Blast Bulkhead no longer spawns, Field Forge CAN be offered.
	StoryState.record(StoryState.RAT_BLACKSMITH_RESCUED)
	PlayerForms.select(0, PlayerForms.TANK)
	var run_after := await _open(FLOOR1_RUN)
	var mgr3 := run_after as RoomRunManager
	await _until(func() -> bool: return mgr3.current_room_index >= 1, 60)
	_check(mgr3.blast_bulkhead_door == null, "Blast Bulkhead does not spawn after Blacksmith is rescued")
	_check(mgr3.can_offer_forge_door(), "Field Forge door can be offered once Blacksmith is rescued")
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

	# Auto-skip the story screen on the next frame so StoryDirector.play() is awaiting `finished`.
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


func _test_field_forge_room_and_deals() -> void:
	print("-- 5. Field Forge Special Run Room & Deals --")
	_setup_clean()
	StoryState.mark_told(IntroState.RESCUED)
	StoryState.record(StoryState.RAT_BLACKSMITH_RESCUED)
	PlayerForms.select(0, PlayerForms.TANK)

	var run_scene := await _open(FLOOR1_RUN)
	var mgr := run_scene as RoomRunManager
	await _until(func() -> bool: return mgr.current_room_index >= 1, 60)
	var index_before := mgr.current_room_index
	mgr.load_field_forge_room()
	await _frames(6)
	_check(mgr.is_in_field_forge, "RoomRunManager enters Field Forge state")
	_check(mgr.current_room_index == index_before, "Field Forge does not increment room index")
	_check(mgr.field_forge_visits_this_floor == 1, "Field Forge visit counter increments")
	_check(not mgr.can_offer_forge_door(), "Field Forge is capped at 1 visit per floor")

	var smith := mgr.current_room_instance.get_node_or_null(^"Rats/Blacksmith") as RatNpc
	_check(smith != null and smith.service == RatNpc.Service.FORGE, "Field Forge room has Blacksmith with Service.FORGE")

	# Test all 3 Forge deals: FORGE_TEMPER, FORGE_HARDEN, FORGE_REFORGE
	var p := mgr.player
	RunPowers.scrap = 200
	# Grant 1 level-1 power so Temper and Reforge are both valid
	var offers := RunPowers.roll_offers(0, p.stats.form_id, &"", 1)
	_check(not offers.is_empty(), "Can roll a starter power for forge tests")
	var starter: PowerData = offers[0]["power"]
	RunPowers.set_level(0, starter.id, 1)

	var d_temper := RatDeal.make(RatDeal.Kind.FORGE_TEMPER, p)
	_check(d_temper != null and d_temper.price == RatDeal.FORGE_TEMPER_PRICE, "FORGE_TEMPER deal created at 55 scrap")
	var d_harden := RatDeal.make(RatDeal.Kind.FORGE_HARDEN, p)
	_check(d_harden != null and d_harden.price == RatDeal.FORGE_HARDEN_PRICE and d_harden.charm in RatDeal.FORGE_CHARMS, "FORGE_HARDEN offers Whetstone or Tar Bark at 50 scrap")
	var d_reforge := RatDeal.make(RatDeal.Kind.FORGE_REFORGE, p)
	_check(d_reforge != null and d_reforge.price == 0 and d_reforge.level == 2, "FORGE_REFORGE offers free Level 1 -> Level 2 swap")

	# Take Reforge (free) and verify old power removed & new power at level 2
	_check(d_reforge.take(p), "FORGE_REFORGE executes cleanly")
	_check(RunPowers.level_of(0, starter.id) == 0, "FORGE_REFORGE removes old Level 1 power")
	_check(RunPowers.level_of(0, d_reforge.power.id) == 2, "FORGE_REFORGE grants new power at Level 2")

	# Take Harden and verify charm added
	_check(d_harden.take(p), "FORGE_HARDEN executes cleanly")
	_check(RunPowers.charm_count(0, d_harden.charm) == 1, "FORGE_HARDEN grants combat charm")

	await _close(run_scene)
