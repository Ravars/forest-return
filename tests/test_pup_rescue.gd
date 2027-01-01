extends SceneTree
## Headless integration test suite for Floor 1 story mission "The Smallest Chute" (Rat Pup Rescue).
## Covers R1 (story facts & idempotent rewards), R2 (P0 pedestal unlock & Hub Pup visibility),
## R3 (Floor 1 Narrow Vent Door gating, P0 Room 1 scaling & post-rescue reset), and
## R4 (floor1_pup_rescue.tscn waves, 3-hit barricade, f1_pup_freed, Drop-Chute carry-over, and P0 fall).

const STORY_SAVE := "user://test_pup_rescue.cfg"
const GARDEN_SAVE := "user://test_pup_garden.cfg"
const HUB := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN := "res://scenes/rooms/floor1_run.tscn"
const PUP_RESCUE := "res://scenes/rooms/floor1_pup_rescue.tscn"

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(120.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("PUP RESCUE: FAILED, still running after %d seconds" % seconds)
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


func _press_escape() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = down
		root.push_input(event)
	await process_frame
	await process_frame


func _dismiss_story(ui: GameUIController) -> void:
	await _dismiss_director(ui.story)


func _dismiss_director(director: StoryDirector) -> void:
	for _i in 360:
		if not director.is_open:
			return
		if director.screen != null and director.screen.visible and director.screen._guard <= 0.0:
			await _press_escape()
		else:
			await process_frame


func _play_and_dismiss(director: StoryDirector, beat_id: StringName) -> void:
	var beat := StoryCatalog.find(beat_id)
	_check(beat != null, "Beat '%s' exists in StoryCatalog" % String(beat_id))
	if beat == null:
		return
	var done := [false]
	_dismiss_when_open(director, done)
	await director.play(beat)
	await _until(func() -> bool: return done[0], 60)


func _dismiss_when_open(director: StoryDirector, done: Array) -> void:
	await _until(func() -> bool: return director.is_open, 120)
	await _dismiss_director(director)
	done[0] = true


func _run() -> void:
	await _test_r1_story_facts_and_rewards()
	await _test_r1_story_panel_preview_no_side_effects()
	await _test_r2_p0_unlock_and_hub_pup()
	await _test_r3_narrow_vent_and_p0_progression()
	await _test_r4_rescue_room_and_drop_chute()
	_cleanup_files()
	print("PUP RESCUE: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# --- R1: Story Cast, State Machine, and Idempotent Beat Rewards ---------------

func _test_r1_story_facts_and_rewards() -> void:
	print("--- R1: Story facts & rewards")
	_setup_clean()
	var director := StoryDirector.new()
	root.add_child(director)
	await _frames(2)

	await _play_and_dismiss(director, &"hub_pup_missing")
	_check(StoryState.count(StoryState.RAT_PUP_QUEST_ACTIVE) == 1, "hub_pup_missing records rat_pup_quest_active")

	await _play_and_dismiss(director, &"f1_pup_freed")
	_check(StoryState.count(StoryState.RAT_PUP_RESCUED) == 1, "f1_pup_freed records rat_pup_rescued")

	await _play_and_dismiss(director, &"hub_pup_rescued")
	_check(HubGarden.scrap == 30 and HubGarden.seeds == 6, "hub_pup_rescued grants +30 Scrap and +6 Seeds")

	await _play_and_dismiss(director, &"hub_pup_rescued")
	_check(HubGarden.scrap == 30 and HubGarden.seeds == 6, "Replaying hub_pup_rescued does not double-award Scrap or Seeds")

	director.queue_free()
	await _frames(3)


func _test_r1_story_panel_preview_no_side_effects() -> void:
	print("--- R1 regression: DevConsole 'beat play' preview grants no rewards or facts")
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.STALKER)
	var hub := await _open(HUB)
	var hub_ui := hub.get_node(^"GameUI") as GameUIController
	var boot := root.get_node_or_null("DevBoot")

	for beat_id: StringName in [&"hub_pup_rescued", &"f1_pup_freed"]:
		var beat := StoryCatalog.find(beat_id)
		_check(beat != null, "Preview beat '%s' exists" % String(beat_id))
		if beat != null and boot != null and boot.console != null:
			boot.console.run_line("beat play " + String(beat_id))
			await _until(func() -> bool: return hub_ui.story.is_open, 120)
			await _dismiss_story(hub_ui)
			await _until(func() -> bool: return not hub_ui.story.is_open, 60)
			await _frames(4)

	_check(not StoryState.was_told(&"hub_pup_rescued"), "Preview of hub_pup_rescued leaves beat untold")
	_check(StoryState.count(&"hub_pup_rescued_rewarded") == 0, "Preview does not set hub_pup_rescued_rewarded")
	_check(HubGarden.scrap == 0 and HubGarden.seeds == 0, "Preview grants no HubGarden scrap or seeds (got %d/%d)" % [HubGarden.scrap, HubGarden.seeds])
	_check(not StoryState.was_told(&"f1_pup_freed") and StoryState.count(StoryState.RAT_PUP_RESCUED) == 0, "Preview of f1_pup_freed does not record rat_pup_rescued")
	await _close(hub)


# --- R2: Unlockable P0 Form and Hub Rat Pup State ----------------------------

func _test_r2_p0_unlock_and_hub_pup() -> void:
	print("--- R2: P0 unlock & Hub Rat Pup")
	_setup_clean()
	IntroState.finish_rescue()

	# Pre-quest: SPROUT locked, pedestal asleep, Hub Pup visible.
	_check(not PlayerForms.is_unlocked(PlayerForms.SPROUT), "SPROUT is locked before rat_pup_quest_active")
	var hub := await _open(HUB)
	var sprout_pedestal := hub.find_child("FormPedestal_Sprout", true, false) as FormPedestal
	var pup_npc := hub.find_child("Pup", true, false) as RatNpc
	_check(sprout_pedestal != null, "base_level.tscn has FormPedestal_Sprout")
	_check(sprout_pedestal != null and sprout_pedestal.visible and not sprout_pedestal.monitoring, "FormPedestal_Sprout is visible and asleep pre-quest")
	_check(pup_npc != null and not pup_npc.visible, "Hub Rat Pup is hidden pre-quest (empty base)")
	await _close(hub)

	# Quest active: SPROUT unlocked, pedestal awake, Hub Pup hidden, free P0 <-> P3 swap.
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	_check(PlayerForms.is_unlocked(PlayerForms.SPROUT), "SPROUT is unlocked while rat_pup_quest_active is set")
	hub = await _open(HUB)
	sprout_pedestal = hub.find_child("FormPedestal_Sprout", true, false) as FormPedestal
	var stalker_pedestal := hub.find_child("FormPedestal_Stalker", true, false) as FormPedestal
	pup_npc = hub.find_child("Pup", true, false) as RatNpc
	_check(sprout_pedestal.visible and sprout_pedestal.monitoring, "FormPedestal_Sprout is active during quest")
	_check(pup_npc != null and not pup_npc.visible, "Hub Rat Pup is hidden while quest is active and not rescued")

	var hero := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	_check(hero != null and hero.stats.form_id == PlayerForms.STALKER, "Hub still defaults to Stalker before selecting Sprout")
	hero.global_position = sprout_pedestal.global_position + Vector3.UP * 0.1
	var swapped_to_sprout := await _until(
		func() -> bool: return PlayerForms.resolve_spawn(hub, ^"PlayerSpawn").stats.form_id == PlayerForms.SPROUT,
		180
	)
	_check(swapped_to_sprout and PlayerForms.get_selected(0) == PlayerForms.SPROUT, "Standing on FormPedestal_Sprout swaps to SPROUT")

	hero = PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	hero.global_position = stalker_pedestal.global_position + Vector3.UP * 0.1
	var swapped_back := await _until(
		func() -> bool: return PlayerForms.resolve_spawn(hub, ^"PlayerSpawn").stats.form_id == PlayerForms.STALKER,
		180
	)
	_check(swapped_back and PlayerForms.get_selected(0) == PlayerForms.STALKER, "Standing on FormPedestal_Stalker swaps freely back to STALKER")
	await _close(hub)

	# Post-rescue: Hub Pup visible permanently, SPROUT unlocked permanently.
	StoryState.record(StoryState.RAT_PUP_RESCUED)
	_check(PlayerForms.is_unlocked(PlayerForms.SPROUT), "SPROUT remains unlocked after rat_pup_rescued")
	hub = await _open(HUB)
	sprout_pedestal = hub.find_child("FormPedestal_Sprout", true, false) as FormPedestal
	pup_npc = hub.find_child("Pup", true, false) as RatNpc
	_check(pup_npc != null and pup_npc.visible, "Hub Rat Pup is visible again after rescue")
	_check(sprout_pedestal != null and sprout_pedestal.visible and sprout_pedestal.monitoring, "FormPedestal_Sprout remains active after rescue")
	await _close(hub)


# --- R3: Floor 1 Narrow Vent Door and P0 Progression -------------------------

func _open_floor1_run() -> RoomRunManager:
	var run := (load(FLOOR1_RUN) as PackedScene).instantiate() as RoomRunManager
	run.room_pool = run.room_pool.duplicate() as FloorRoomPool
	run.room_pool.hideout_door_chance = 0.0
	run.room_pool.chamber_scene_path = ""
	run.auto_change_scene_to_vent = false
	root.add_child(run)
	current_scene = run
	await _frames(6)
	return run


func _test_r3_narrow_vent_and_p0_progression() -> void:
	print("--- R3: Floor 1 Narrow Vent Door & P0 progression")

	# 3a. Pre-quest: no Narrow Vent Door spawns.
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.STALKER)
	var run := await _open_floor1_run()
	_check(run.narrow_vent_door == null, "Pre-quest Floor 1 Room 1 spawns no narrow_vent_door")
	run.force_win_current_room()
	await _frames(4)
	run.player.global_position = run.active_doors[0].global_position + Vector3.UP * 0.1
	run.active_doors[0].interact(run.player)
	await _until(func() -> bool: return run.current_room_index == 2, 60)
	_check(run.current_room_index == 2 and run.narrow_vent_door == null, "Pre-quest Floor 1 Room 2 spawns no narrow_vent_door")
	await _close(run)

	# 3b. Active quest as grown form (STALKER): spawns by Room 1 or 2, blocks entry, tells f1_vent_too_big once.
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.STALKER)
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	run = await _open_floor1_run()
	if run.narrow_vent_door == null:
		run.force_win_current_room()
		await _frames(4)
		run.player.global_position = run.active_doors[0].global_position + Vector3.UP * 0.1
		run.active_doors[0].interact(run.player)
		await _until(func() -> bool: return run.current_room_index == 2, 60)
	_check(run.narrow_vent_door != null, "Active quest spawns narrow_vent_door by Room 1 or Room 2 for grown form")
	run.force_win_current_room()
	await _frames(4)
	_check(run.narrow_vent_door.is_unlocked, "narrow_vent_door unlocks when room is cleared")

	var blocked_count := [0]
	var entered_count := [0]
	run.narrow_vent_blocked.connect(func(_door: RoomExitDoor, _blocker: PlayerBase) -> void: blocked_count[0] += 1)
	run.narrow_vent_entered.connect(func(_door: RoomExitDoor) -> void: entered_count[0] += 1)

	var ui := run.get_node(^"GameUI") as GameUIController
	run.player.global_position = run.narrow_vent_door.global_position + Vector3.UP * 0.1
	await _until(func() -> bool: return blocked_count[0] >= 1 and ui.story.is_open, 120)
	_check(blocked_count[0] == 1 and entered_count[0] == 0, "Grown form hitting narrow_vent_door emits door_blocked without entering")
	_check(ui.story.is_open and StoryState.was_told(&"f1_vent_too_big"), "First blocked attempt opens f1_vent_too_big")
	await _dismiss_story(ui)

	# Step away so body_exited resets _blocked_bodies, then collide again for world prompt.
	var room_entry := run.current_room_instance.get_node_or_null(^"InteriorSlots/EntryPoint") as Marker3D
	run.player.global_position = room_entry.global_position if room_entry != null else Vector3.ZERO
	await _frames(5)
	run.player.global_position = run.narrow_vent_door.global_position + Vector3.UP * 0.1
	await _frames(5)
	var prompts := run.current_room_instance.find_children("*", "FloatingDamageNumber3D", true, false)
	_check(blocked_count[0] == 2 and not ui.story.is_open, "Repeat blocked attempt emits door_blocked without replaying f1_vent_too_big")
	_check(prompts.size() > 0 or ui.hud._context_pill.visible, "Repeat blocked attempt shows world/HUD prompt")
	await _close(run)

	# 3c. Active quest as SPROUT: deterministic Room 1 vent door, lighter Room 1 wave & 0.65 damage modifier, SPROUT enters.
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.SPROUT)
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	run = await _open_floor1_run()
	_check(run.player != null and run.player.stats.form_id == PlayerForms.SPROUT, "Floor 1 spawns P0 SPROUT when selected")
	_check(run.current_room_index == 1 and run.narrow_vent_door != null, "P0 Room 1 deterministically spawns narrow_vent_door")
	var total_max_enemies := 0
	if run.current_encounter != null:
		for wave in run.current_encounter.waves:
			for entry in wave.entries:
				total_max_enemies += entry.max_count
	_check(run.current_encounter != null and run.current_encounter.waves.size() <= 2 and total_max_enemies <= 4, "P0 Room 1 uses lighter quest encounter (%d max enemies)" % total_max_enemies)
	_check(is_equal_approx(run.player.health.damage_multiplier, RoomRunManager.P0_QUEST_R1_DAMAGE_SCALE), "P0 Room 1 applies 0.65 quest damage modifier")

	var vent_entered := [0]
	var door_selected := [0]
	run.narrow_vent_entered.connect(func(_door: RoomExitDoor) -> void: vent_entered[0] += 1)
	run.door_selected.connect(func(_door: RoomExitDoor, _idx: int) -> void: door_selected[0] += 1)

	run.force_win_current_room()
	await _frames(4)
	run.player.global_position = run.narrow_vent_door.global_position + Vector3.UP * 0.1
	run.narrow_vent_door.interact(run.player)
	await _frames(6)
	_check(vent_entered[0] == 1 and door_selected[0] == 1, "SPROUT entering narrow_vent_door emits narrow_vent_entered & door_selected")
	await _close(run)

	# 3d. Post-rescue P0 run: normal Room 1 (no vent door, damage_multiplier == 1.0).
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.SPROUT)
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	StoryState.record(StoryState.RAT_PUP_RESCUED)
	run = await _open_floor1_run()
	_check(run.narrow_vent_door == null, "Post-rescue P0 Floor 1 spawns no narrow_vent_door")
	_check(is_equal_approx(run.player.health.damage_multiplier, 1.0), "Post-rescue P0 Room 1 restores damage_multiplier to 1.0")
	await _close(run)


# --- R4: Rescue Room (floor1_pup_rescue.tscn) --------------------------------

func _test_r4_rescue_room_and_drop_chute() -> void:
	print("--- R4: floor1_pup_rescue.tscn, barricade, Drop-Chute & P0 fall")

	# 4a. Full rescue + Drop-Chute scrap/seed carry-over + Hub reward.
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.SPROUT)
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	RunPowers.start_new_run()
	RunPowers.scrap = 15
	RunPowers.seeds = 2

	var rescue := await _open(PUP_RESCUE) as Floor1PupRescue
	_check(rescue != null, "Instantiated Floor1PupRescue")
	rescue.auto_change_scene_to_hub = false

	var p0 := get_first_node_in_group(&"player") as PlayerBase
	_check(p0 is PlayerSprout, "Rescue room spawns PlayerSprout")
	_check(rescue.barricade.is_locked and not rescue.drop_chute.is_unlocked, "Barricade and Drop-Chute start locked")

	# Attack barricade while enemies are still alive -> no progress.
	p0.global_position = rescue.barricade.global_position + Vector3(0.0, 0.1, 1.2)
	p0.rotation.y = 0.0
	p0.input_controller.press_simulated_action(&"attack_light")
	await _frames(25)
	_check(not rescue.barricade.is_broken and rescue.barricade.hits_taken == 0, "Barricade ignores hits before enemies are cleared")

	rescue.force_clear_enemies()
	await _frames(6)
	_check(not rescue.barricade.is_locked, "Barricade unlocks after enemies are cleared")

	# Punch barricade 3 times to shatter it.
	for _punch in 12:
		if rescue.barricade.is_broken:
			break
		p0.global_position = rescue.barricade.global_position + Vector3(0.0, 0.1, 1.2)
		p0.rotation.y = 0.0
		p0.input_controller.press_simulated_action(&"attack_light")
		await _frames(24)

	_check(rescue.barricade.is_broken, "3 punches shatter the scrap barricade")
	_check(StoryState.count(StoryState.RAT_PUP_RESCUED) == 1, "Shattering barricade records rat_pup_rescued")
	await _until(func() -> bool: return rescue.ui.story.is_open, 120)
	_check(rescue.ui.story.is_open, "f1_pup_freed dialogue opens after barricade shatters")
	await _dismiss_story(rescue.ui)
	_check(StoryState.was_told(&"f1_pup_freed"), "f1_pup_freed marked as told")
	await _until(func() -> bool: return rescue.drop_chute.is_unlocked, 60)
	_check(rescue.drop_chute.is_unlocked, "Drop-Chute opens once Pup is freed")

	# Carry collected scrap & seeds down the Drop-Chute to base_level.tscn.
	var return_target := [""]
	rescue.returning_to_hub.connect(func(path: String) -> void: return_target[0] = path)
	_check(RunPowers.scrap == 15 and RunPowers.seeds == 2, "Run scrap and seeds remain intact in rescue room")
	p0.global_position = rescue.drop_chute.global_position + Vector3.UP * 0.1
	rescue.drop_chute.interact(p0)
	await _frames(6)
	_check(return_target[0] == HUB, "Entering Drop-Chute routes back to base_level.tscn")
	await _close(rescue)

	var hub := await _open(HUB)
	var hub_ui := hub.get_node(^"GameUI") as GameUIController
	await _until(func() -> bool: return hub_ui.story.is_open, 240)
	_check(hub_ui.story.is_open, "Returning to hub opens hub_pup_rescued")
	await _dismiss_story(hub_ui)
	await _until(func() -> bool: return hub_ui.hud._scrap_counter.amount == 45 and hub_ui.hud._seed_counter.amount == 8, 30)
	_check(StoryState.was_told(&"hub_pup_rescued"), "hub_pup_rescued marked as told")
	_check(HubGarden.scrap == 45 and HubGarden.seeds == 8, "Hub receives carried 15 scrap + 2 seeds plus +30 scrap + +6 seeds bonus (got %d/%d)" % [HubGarden.scrap, HubGarden.seeds])
	_check(hub_ui.hud._scrap_counter.amount == 45 and hub_ui.hud._seed_counter.amount == 8, "Hub HUD counters reflect carried + bonus Scrap (45) and Seeds (8) (got %d/%d)" % [hub_ui.hud._scrap_counter.amount, hub_ui.hud._seed_counter.amount])
	await _close(hub)

	# 4b. Failure case: P0 falls in rescue room -> returns normally while keeping quest active.
	_setup_clean()
	IntroState.finish_rescue()
	PlayerForms.select(0, PlayerForms.SPROUT)
	StoryState.record(StoryState.RAT_PUP_QUEST_ACTIVE)
	rescue = await _open(PUP_RESCUE) as Floor1PupRescue
	rescue.auto_change_scene_to_hub = false
	p0 = get_first_node_in_group(&"player") as PlayerBase
	p0.hurtbox.invulnerable = false
	p0.health.apply_damage(HitData.create(99999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))
	await _until(func() -> bool: return rescue.ui.death_screen.visible, 120)
	_check(rescue.ui.death_screen.visible, "ReabsorbedSummaryScreen opens when P0 falls in rescue room")
	_check(StoryState.count(StoryState.RAT_PUP_QUEST_ACTIVE) == 1 and StoryState.count(StoryState.RAT_PUP_RESCUED) == 0, "Quest stays active and pup unrescued when P0 falls")
	await _close(rescue)
