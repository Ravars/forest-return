extends SceneTree
## Headless verification suite for Step 1 of the unified Dev Console:
## DevBoot autoload, command help & error handling, byte-for-byte sandbox isolation,
## Story Points chain & completeness, .ready/.active/.home contracts, pause safety, and combat commands.

const DevPoints := preload("res://scripts/dev/dev_points.gd")

const REAL_STORY := "user://test_dev_console_real_story.cfg"
const REAL_GARDEN := "user://test_dev_console_real_garden.cfg"
const HUB := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN := "res://scenes/rooms/floor1_run.tscn"
const FLOOR2_RUN := "res://scenes/rooms/floor2_run.tscn"

var _failures := 0
var _console: Node = null


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(120.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("DEV CONSOLE: FAILED, still running after %d seconds" % seconds)
	_cleanup()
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


func _cleanup() -> void:
	paused = false
	if _console != null and _console.sandbox != null and _console.sandbox.is_active:
		_console.sandbox.disable()
	for file: String in [
		REAL_STORY, REAL_STORY + ".broken",
		REAL_GARDEN, REAL_GARDEN + ".broken",
		"user://dev/story.cfg", "user://dev/garden.cfg",
	]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	StoryState.path = StoryState.DEFAULT_PATH
	HubGarden.path = HubGarden.DEFAULT_PATH
	PlayerForms.story_locks = false
	PlayerForms._selected[0] = &""


func _run() -> void:
	print("=== Dev Console (Step 1) Tests ===")
	await _frames(4)
	var boot := root.get_node_or_null(^"DevBoot")
	_check(boot != null and boot.console != null, "DevBoot autoload instantiated DevConsole in debug build")
	if boot == null or boot.console == null:
		_cleanup()
		quit(1)
		return
	_console = boot.console
	_console.auto_change_scene = false

	_test_commands_help_and_errors()
	_test_sandbox_byte_for_byte_and_undo()
	_test_story_points_completeness_and_ready()
	await _test_active_points_spawn_quest_doors()
	await _test_home_point_pause_and_combat_commands()
	await _test_step2_items_tools_hotkeys_and_scripts()
	_test_step3_pages_pinning_and_mobile()

	_cleanup()
	if _failures > 0:
		print("DEV CONSOLE: FAILED (%d failures)" % _failures)
		quit(1)
		return
	print("DEV CONSOLE: ALL PASSED")
	quit(0)


func _test_commands_help_and_errors() -> void:
	print("-- 1. Command help, error sentences, typos & chaining --")
	var names: Array[String] = _console.commands.all_names()
	_check(names.size() >= 20, "At least 20 Step 1 commands registered (%d)" % names.size())
	var all_have_help := true
	for n: String in names:
		var info: Dictionary = _console.commands.get_command(n)
		if String(info.get("help", "")).strip_edges().is_empty():
			all_have_help = false
	_check(all_have_help, "Every registered command has help text")

	var typo: Dictionary = _console.run_line("powr thornskin")
	_check(not typo["ok"] and String(typo["text"]).contains("power"), "Typo 'powr' suggests 'power'")

	var bad_goto: Dictionary = _console.run_line("goto nowhere_place")
	_check(not bad_goto["ok"] and not String(bad_goto["text"]).is_empty(), "Invalid goto returns readable error sentence")

	var bad_weapon: Dictionary = _console.run_line("weapon tank 99")
	_check(not bad_weapon["ok"] and String(bad_weapon["text"]).contains("0 to 3"), "Out-of-range weapon level returns readable error")

	var bad_fact: Dictionary = _console.run_line("fact runs not_a_number")
	_check(not bad_fact["ok"], "Non-integer fact value returns readable error")

	var comps: Array = _console.commands.complete("point black")
	_check(not comps.is_empty() and String(comps[0]["value"]).begins_with("blacksmith"), "Autocomplete suggests blacksmith points")


func _test_sandbox_byte_for_byte_and_undo() -> void:
	print("-- 2. Byte-for-byte sandbox isolation, real-save guard, snapshots & undo --")
	StoryState.path = REAL_STORY
	HubGarden.path = REAL_GARDEN
	StoryState.reset()
	StoryState.set_count(StoryState.RUNS, 2)
	HubGarden.scrap = 77
	HubGarden.seeds = 5
	HubGarden.save()
	StoryState.save()

	var real_story_bytes := FileAccess.get_file_as_bytes(REAL_STORY)
	var real_garden_bytes := FileAccess.get_file_as_bytes(REAL_GARDEN)
	_check(not real_story_bytes.is_empty() and not real_garden_bytes.is_empty(), "Real save files exist before sandbox")

	# Guard prevents accidental real-save mutation without `!`
	var blocked: Dictionary = _console.run_line("fact runs 99")
	_check(not blocked["ok"] and String(blocked["text"]).contains("sandbox on"), "Mutating real save without sandbox or '!' is blocked")
	_check(StoryState.count(StoryState.RUNS) == 2, "Blocked mutation left real save untouched")

	# Enable sandbox, mutate heavily, test snapshot & undo, then disable sandbox
	_check(_console.run_line("sandbox on")["ok"], "sandbox on succeeds")
	_check(_console.sandbox.is_active and _console._corner_badge.visible, "Sandbox badge is visible when active")
	_check(_console.run_line("fact runs 42; weapon tank 2")["ok"], "Chained sandbox mutations succeed")
	_check(StoryState.count(StoryState.RUNS) == 42 and HubGarden.weapon_level(PlayerForms.TANK) == 2, "Sandbox state reflects mutations")

	_check(_console.run_line("save mid_test")["ok"], "save snapshot succeeds")
	_check(_console.run_line("undo")["ok"], "undo succeeds")
	_check(HubGarden.weapon_level(PlayerForms.TANK) == 0, "undo reverted weapon mutation")
	_check(_console.run_line("load mid_test")["ok"], "load snapshot succeeds")
	_check(HubGarden.weapon_level(PlayerForms.TANK) == 2, "load snapshot restored Tank weapon level 2")

	_check(_console.run_line("sandbox off")["ok"], "sandbox off succeeds")
	_check(not _console.sandbox.is_active and not _console._corner_badge.visible, "Sandbox badge hides on sandbox off")

	var after_story_bytes := FileAccess.get_file_as_bytes(REAL_STORY)
	var after_garden_bytes := FileAccess.get_file_as_bytes(REAL_GARDEN)
	_check(after_story_bytes == real_story_bytes, "Real story.cfg is identical byte-for-byte after sandbox")
	_check(after_garden_bytes == real_garden_bytes, "Real garden.cfg is identical byte-for-byte after sandbox")


func _test_story_points_completeness_and_ready() -> void:
	print("-- 3. Story points chain, completeness guard & .ready beat picks --")
	# Every point reachable from `new`
	var all_reachable := true
	for p: StringName in DevPoints.ORDER:
		var chain := DevPoints.resolve_chain(p)
		if chain.is_empty() or chain[0] != &"new" or chain[chain.size() - 1] != p:
			all_reachable = false
	_check(all_reachable, "Every story point resolves a clean chain starting from 'new'")

	# Completeness guard: every *_quest_active fact on StoryState has .ready, .active, .home points
	var quest_facts := [
		{"fact": StoryState.RAT_PUP_QUEST_ACTIVE, "prefix": "pup"},
		{"fact": StoryState.RAT_BLACKSMITH_QUEST_ACTIVE, "prefix": "blacksmith"},
		{"fact": StoryState.RAT_GARDENER_QUEST_ACTIVE, "prefix": "gardener"},
	]
	var all_triplets := true
	for q: Dictionary in quest_facts:
		for suffix: String in [".ready", ".active", ".home"]:
			if not DevPoints.has(StringName(String(q["prefix"]) + suffix)):
				all_triplets = false
	_check(all_triplets, "Every *_quest_active mission has .ready, .active, and .home points")

	# Each .ready point causes StoryCatalog.pick(HUB, &"") to pick that mission's intro beat
	var ready_checks := [
		{"point": "pup.ready", "beat": &"hub_pup_missing"},
		{"point": "blacksmith.ready", "beat": &"hub_blacksmith_missing"},
		{"point": "gardener.ready", "beat": &"hub_gardener_missing"},
	]
	for rc: Dictionary in ready_checks:
		var res: Dictionary = _console.run_line("point " + String(rc["point"]))
		_check(res["ok"], "point %s succeeds" % rc["point"])
		var picked := StoryCatalog.pick(StoryBeat.Moment.HUB, &"")
		_check(picked != null and picked.id == rc["beat"], "At %s, Hub picks %s" % [rc["point"], rc["beat"]])

	# `point next` advances along ORDER
	_console.run_line("point pup.ready")
	_console.run_line("point next")
	_check(_console.sandbox.active_point == &"pup.active", "'point next' advances from pup.ready to pup.active")


func _test_active_points_spawn_quest_doors() -> void:
	print("-- 4. .active points spawn their floor quest doors --")
	# pup.active -> Floor 1 Narrow Vent
	_console.run_line("point pup.active")
	var f1_pup := await _open(FLOOR1_RUN)
	var mgr_pup := f1_pup as RoomRunManager
	await _until(func() -> bool: return mgr_pup.current_room_index >= 1, 60)
	_check(mgr_pup.narrow_vent_door != null, "At pup.active, Floor 1 Room 1 spawns Narrow Vent door")
	await _close(f1_pup)

	# blacksmith.active -> Floor 1 Blast Bulkhead
	_console.run_line("point blacksmith.active")
	var f1_smith := await _open(FLOOR1_RUN)
	var mgr_smith := f1_smith as RoomRunManager
	await _until(func() -> bool: return mgr_smith.current_room_index >= 1, 60)
	_check(mgr_smith.blast_bulkhead_door != null, "At blacksmith.active, Floor 1 Room 1 spawns Blast Bulkhead door")
	await _close(f1_smith)

	# gardener.active -> Floor 2 Broken Sluice
	_console.run_line("point gardener.active")
	var f2_gard := await _open(FLOOR2_RUN)
	var mgr_gard := f2_gard as RoomRunManager
	await _until(func() -> bool: return mgr_gard.current_room_index >= 1, 60)
	_check(mgr_gard.broken_sluice_door != null, "At gardener.active, Floor 2 Room 1 spawns Broken Sluice door")
	await _close(f2_gard)


func _test_home_point_pause_and_combat_commands() -> void:
	print("-- 5. blacksmith.home, pause safety, god & heal commands --")
	_console.run_line("point blacksmith.home")
	var picked := StoryCatalog.pick(StoryBeat.Moment.HUB, &"")
	_check(picked != null and picked.id == &"hub_blacksmith_rescued", "At blacksmith.home, Hub picks hub_blacksmith_rescued")

	var hub := await _open(HUB)
	var smith := hub.find_child("Blacksmith", true, false) as RatNpc
	_check(smith != null and smith.visible and smith.service == RatNpc.Service.ANVIL, "At blacksmith.home, Blacksmith Anvil is active in Hub")

	# Pause ownership
	paused = false
	_console.open_console()
	_check(paused and _console.is_open, "Opening DevConsole pauses the game so typing never moves the hero")
	_console.close_console()
	_check(not paused and not _console.is_open, "Closing DevConsole restores unpaused state")

	# God mode & heal
	var player := CoopPlayerSpawner.find_player_by_index(hub, 0)
	_console.run_line("god on")
	_check(player != null and player.hurtbox.ignores_hits, "'god on' sets player.hurtbox.ignores_hits")
	player.health.current_health = 10.0
	_console.run_line("heal")
	_check(is_equal_approx(player.health.current_health, player.health.max_health), "'heal' restores full health")
	_console.run_line("god off")
	_check(not player.hurtbox.ignores_hits, "'god off' clears ignores_hits")

	await _close(hub)


func _test_step2_items_tools_hotkeys_and_scripts() -> void:
	print("-- 6. Step 2 commands: items, speed, hurt, audio, perf, bind & run script --")
	var names: Array[String] = _console.commands.all_names()
	_check(names.size() >= 45, "At least 45 Step 1+2 commands registered (%d)" % names.size())

	# Powers, build, charm, keep
	_check(_console.run_line("power thornskin 3")["ok"], "'power thornskin 3' succeeds")
	_check(RunPowers.level_of(0, &"thornskin") == 3, "thornskin set to level 3")
	_check(_console.run_line("power none")["ok"], "'power none' clears powers")
	_check(RunPowers.level_of(0, &"thornskin") == 0, "thornskin cleared to 0")
	_check(_console.run_line("build 3")["ok"], "'build 3' rolls random powers")
	_check(_console.run_line("charm whetstone 2")["ok"], "'charm whetstone 2' adds charms")
	_check(RunPowers.charm_count(0, RunCharms.WHETSTONE) == 2, "whetstone count is 2")
	_check(_console.run_line("charm none")["ok"], "'charm none' clears charms")
	_check(RunPowers.charm_count(0, RunCharms.WHETSTONE) == 0, "whetstone count cleared")
	_check(_console.run_line("keep on")["ok"] and RunPowers.keep_between_runs, "'keep on' enables keep_between_runs")
	_check(_console.run_line("keep off")["ok"] and not RunPowers.keep_between_runs, "'keep off' disables keep_between_runs")

	# Speed via TimeScaleCoordinator
	_check(_console.run_line("speed 0.5")["ok"] and is_equal_approx(Engine.time_scale, 0.5), "'speed 0.5' sets time scale via TimeScaleCoordinator")
	_check(_console.run_line("speed 1")["ok"] and is_equal_approx(Engine.time_scale, 1.0), "'speed 1' releases speed lock back to 1.0")

	# Audio & perf
	_check(_console.run_line("audio")["ok"], "'audio' summary succeeds")
	_check(_console.run_line("audio missing")["ok"], "'audio missing' succeeds")
	_check(_console.commands.complete("audio play ") is Array, "'audio play ' autocomplete does not crash")
	_check(_console.run_line("perf mini")["ok"], "'perf mini' succeeds")
	_check(_console.run_line("perf off")["ok"], "'perf off' succeeds")

	# Bind / unbind
	_check(_console.run_line("bind f7 god on")["ok"], "'bind f7 god on' succeeds")
	_check(_console.run_line("bind")["ok"] and String(_console.run_line("bind")["text"]).contains("F7"), "'bind' lists F7 binding")
	_check(_console.run_line("unbind f7")["ok"], "'unbind f7' removes binding")

	# Script runner
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://dev/scripts"))
	var script_path := "user://dev/scripts/test_console_script.txt"
	var f := FileAccess.open(script_path, FileAccess.WRITE)
	f.store_string("# test script\nkeep on\ncharm magnet 1\n")
	f.close()
	var run_res: Dictionary = _console.run_line("run test_console_script")
	_check(run_res["ok"] and RunPowers.keep_between_runs and RunPowers.charm_count(0, RunCharms.MAGNET) == 1, "'run <script>' executes script file lines")
	_console.run_line("keep off; charm none")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(script_path))

	var bundled_scripts: Array[String] = _console.list_script_files()
	_check(bundled_scripts.has("m1_pup_ready") and bundled_scripts.has("m2_rat_door_ready") and bundled_scripts.has("m3_blacksmith_run") and bundled_scripts.has("m4_gardener_run"), "Bundled mission test scripts are listed by 'run' autocomplete (%d found)" % bundled_scripts.size())
	_check(_console.run_line("run m2_rat_door_ready")["ok"] and _console.sandbox.active_point == &"door.ready", "'run m2_rat_door_ready' executes bundled mission script cleanly")

	# Hurt & calm in a live hub
	_console.run_line("point blacksmith.home")
	var hub := await _open(HUB)
	var player := CoopPlayerSpawner.find_player_by_index(hub, 0)
	_console.run_line("hurt 50%")
	_check(player.health.current_health < player.health.max_health and player.health.current_health >= 1.0, "'hurt 50%' reduces health without killing")
	_console.run_line("calm on")
	_check(_console.tryout.hold_attacks, "'calm on' enables hold_attacks")
	_console.run_line("calm off")
	_check(not _console.tryout.hold_attacks, "'calm off' disables hold_attacks")

	# Hitbox/Hurtbox 3D visualizer
	_check(_console.run_line("hitboxes on")["ok"], "'hitboxes on' succeeds")
	await _frames(3)
	var overlay_n: int = int(_console.hitbox_visualizer.call(&"get_overlay_count"))
	_check(overlay_n > 0, "'hitboxes on' attaches 3D overlays to live Hitbox3D/Hurtbox3D shapes (%d)" % overlay_n)
	_check(_console.run_line("hitboxes off")["ok"], "'hitboxes off' succeeds")
	await _frames(2)
	_check(int(_console.hitbox_visualizer.call(&"get_overlay_count")) == 0, "'hitboxes off' removes all overlays cleanly")

	# Menu-free Pause + Free Camera
	_console.open_console()
	_check(_console.run_line("pause on")["ok"] and _console.dev_paused and paused, "'pause on' freezes the game without opening the pause menu")
	_console.close_console()
	_check(paused and _console.dev_paused, "Closing console keeps the game frozen while 'pause on' is active")
	_check(_console.run_line("freecam on")["ok"] and bool(_console.free_camera.get(&"enabled")), "'freecam on' enables free-look 3D camera while paused")
	var fc_cam: Camera3D = _console.free_camera.call(&"get_camera") as Camera3D
	_check(fc_cam != null and fc_cam.current, "Free camera becomes the active current Camera3D")
	_check(_console.run_line("freecam off")["ok"] and not bool(_console.free_camera.get(&"enabled")), "'freecam off' restores gameplay camera")
	_check(_console.run_line("pause off")["ok"] and not _console.dev_paused and not paused, "'pause off' resumes gameplay cleanly")

	# Viewport debug draw modes
	_check(_console.run_line("render lighting")["ok"] and root.debug_draw == Viewport.DEBUG_DRAW_LIGHTING, "'render lighting' sets Viewport.DEBUG_DRAW_LIGHTING (clay view)")
	_check(_console.run_line("render wireframe")["ok"] and root.debug_draw == Viewport.DEBUG_DRAW_WIREFRAME, "'render wireframe' sets Viewport.DEBUG_DRAW_WIREFRAME")
	_check(_console.run_line("render unshaded")["ok"] and root.debug_draw == Viewport.DEBUG_DRAW_UNSHADED, "'render unshaded' sets Viewport.DEBUG_DRAW_UNSHADED")
	_check(_console.run_line("render normal")["ok"] and root.debug_draw == Viewport.DEBUG_DRAW_DISABLED, "'render normal' restores default rendering")
	await _close(hub)

	# Empty base + Mission 2: The Rat Door & Lantern Wall
	_console.run_line("point new")
	var empty_hub := await _open(HUB)
	var visible_rats := 0
	for child in get_nodes_in_group(&"hub_rats"):
		if child is RatNpc and (child as RatNpc).visible:
			visible_rats += 1
	_check(visible_rats == 0, "Empty Base: 0 rats are visible in a new game (got %d)" % visible_rats)
	await _close(empty_hub)

	_console.run_line("point door.ready")
	var door_hub := await _open(HUB)
	var life := door_hub.get_node(^"HubLife") as HubLife
	var elder := door_hub.find_child("Elder", true, false) as RatNpc
	var villager := door_hub.find_child("Villager", true, false) as RatNpc
	_check(not elder.visible and not villager.visible, "At door.ready, Elder and Villager are still behind the Rat Door")
	_check(life.rat_door != null, "HubLife creates RatDoor behind The Spill")
	_console.run_line("area spill")
	await _frames(3)
	life.rat_door.call(&"open_door")
	await _frames(3)
	_check(StoryState.count(StoryState.RAT_DOOR_OPEN) == 1, "Opening RatDoor records rat_door_open")
	_check(elder.visible and villager.visible, "Opening RatDoor welcomes Elder and Villager into the Base")
	_check(int(life.rat_door.call(&"get_lit_lantern_count")) == 2, "Lantern Wall lights 2/8 lanterns (Pup + Elder)")
	await _close(door_hub)


func _test_step3_pages_pinning_and_mobile() -> void:
	print("-- 7. Step 3 visual pages, pinning & mobile Points entry --")
	paused = false
	_console.open_page(&"points")
	_check(_console.is_open and _console.current_page == &"points" and paused, "open_page('points') opens Points tab and pauses")
	_console.select_page(&"powers")
	_check(_console.current_page == &"powers", "select_page('powers') switches to Powers tab")
	var powers_page: Node = _console._pages.get(&"powers")
	if powers_page != null:
		_check(bool(powers_page.call(&"apply_example_build", "Swamp Briar")), "Powers page applies 'Swamp Briar' example build")
		_check(RunPowers.level_of(0, &"swamp_briar") == 1 and RunPowers.level_of(0, &"bramble_blow") == 2 and RunPowers.level_of(0, &"rooting_spores") == 0, "Swamp Briar build sets Thorn+Sludge+Swamp Briar and clears unrelated powers")
		_check(_console.run_line("power all max")["ok"], "'power all max' succeeds")
		_check(RunPowers.level_of(0, &"bramble_blow") == 3 and RunPowers.level_of(0, &"swamp_briar") == 1, "'power all max' clamps each power to its max_level()")
		_console.run_line("power none")
	_console.set_pinned(true)
	_check(_console.is_pinned and not paused, "Pinning Powers page unpauses the game so you can play alongside it")
	_console.select_page(&"console")
	_check(not _console.is_pinned and paused, "Switching back to Console auto-unpins and pauses")
	_console.select_page(&"story")
	_check(_console.current_page == &"story", "select_page('story') switches to Story tab")
	_console.select_page(&"enemies")
	_check(_console.current_page == &"enemies", "select_page('enemies') switches to Enemies tab")
	var enemies_page: Node = _console._pages.get(&"enemies")
	if enemies_page != null:
		var ec: int = int(enemies_page.call(&"get_enemy_count"))
		_check(ec >= 15, "Enemies tab discovered enemy archetypes (%d)" % ec)
		_check(bool(enemies_page.call(&"select_enemy", "compactor")), "Enemies tab loads compactor_stats.tres for live tuning")
	_console.select_page(&"audio")
	_check(_console.current_page == &"audio", "select_page('audio') switches to Audio tab")

	# Audio page filters (group dropdown, status toggles, search input) & live feed
	var audio_page: Node = _console._pages.get(&"audio")
	var mon: Node = root.get_node_or_null("AudioMonitor")
	if audio_page != null and mon != null:
		var total_rows: int = int(audio_page.call(&"get_visible_row_count"))
		_check(total_rows == int(mon.call(&"get_catalog_count")) and total_rows > 0, "Audio page shows full catalog (%d clips, no 80-item cap)" % total_rows)
		var groups: Array = mon.get(&"groups")
		if not groups.is_empty():
			var first_group := String(groups[0])
			audio_page.call(&"set_group_filter", first_group)
			var group_rows: int = int(audio_page.call(&"get_visible_row_count"))
			_check(group_rows > 0 and group_rows < total_rows, "Audio page group filter narrows rows (%s -> %d)" % [first_group, group_rows])
			audio_page.call(&"set_group_filter", "All")
		var catalog: Array = mon.get(&"catalog")
		if not catalog.is_empty():
			var sample_rel := String(catalog[0])
			audio_page.call(&"set_search_query", sample_rel.get_file())
			var search_rows: int = int(audio_page.call(&"get_visible_row_count"))
			_check(search_rows >= 1 and search_rows < total_rows, "Audio page search filter narrows rows (%s -> %d)" % [sample_rel.get_file(), search_rows])
			audio_page.call(&"set_search_query", "")
			mon.call(&"reset_counts")
			audio_page.call(&"set_status_filter", "played")
			_check(int(audio_page.call(&"get_visible_row_count")) == 0, "Audio page 'Played' filter shows 0 after reset")
			var sample_stream := load("res://assets/audio/" + sample_rel) as AudioStream
			mon.call(&"record_play", sample_stream, &"SFX", "TestSource")
			_check(int(audio_page.call(&"get_visible_row_count")) == 1, "Audio page updates live when AudioMonitor records a play")
			audio_page.call(&"set_status_filter", "all")
			mon.call(&"reset_counts")

	_console.close_console()
	_check(not _console.is_open and not paused, "close_console() closes and unpauses")

	# Mobile DEV button opens directly on Points page
	_console.set_mobile_toggle_forced(true)
	_check(_console.mobile_dev_button != null and _console.mobile_dev_button.visible, "Mobile DEV button visible when forced")
	_console.mobile_dev_button.pressed.emit()
	_check(_console.is_open and _console.current_page == &"points", "Mobile DEV button opens DevConsole directly on Points page")
	_console.mobile_dev_button.pressed.emit()
	_check(not _console.is_open, "Second tap on mobile DEV button closes DevConsole")
	_console.set_mobile_toggle_forced(false)
