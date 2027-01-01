class_name GameUIController
extends Node
## The UI of every playable scene: binds the HUD, the pause menu, the rewards, the rats and the summary
## to the players, the room manager and the boss arenas.

signal play_again_requested(target_scene_path: String)
signal return_to_tree_requested(target_scene_path: String)
signal main_menu_requested(target_scene_path: String)

const BASE_HUB_SCENE := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FAULT_BANNER_DELAY := 2.4
## Long enough to read the clue that came with it.
const RARE_SEED_DELAY := 3.6
const BOSS_SCRAP := 80
## On top of that when the plant was already freed on an earlier run.
const REPEAT_BOSS_SCRAP := 40
const COLOR_SHUT_DOWN := Color("#FF9E2C")
## The freed plant blooms and the words "Freed" are read before the seed leaves it.
const SEED_DELAY := 1.6
## How far it reaches to the front, and how high its dome is.
const HARVESTER_WRECK := Vector2(2.4, 2.3)
const MAIN_MENU_SCENE := "res://scenes/temp_playtest/playtest_main_menu.tscn"
const CURSOR_POINTER := preload("res://assets/ui/cursor_pointer.svg")
const CURSOR_AIM := preload("res://assets/ui/cursor_aim.svg")
const CURSOR_POINTER_HOTSPOT := Vector2(4.0, 4.0)
const CURSOR_AIM_HOTSPOT := Vector2(20.0, 20.0)

@export var player_path: NodePath
@export var room_run_manager_path: NodePath
@export var boss_arena_path: NodePath
@export var default_room_code: String = "FL-01 · RM 01"
@export var reload_on_return_to_tree: bool = true
@export_file("*.tscn") var play_again_scene_path: String = FLOOR1_RUN_SCENE
@export_file("*.tscn") var return_to_tree_scene_path: String = BASE_HUB_SCENE
@export_file("*.tscn") var main_menu_scene_path: String = MAIN_MENU_SCENE

@onready var hud: HudScreen = $HudScreen
@onready var death_screen: ReabsorbedSummaryScreen = $ReabsorbedSummaryScreen
@onready var mobile_controls: MobileControlsOverlay = $MobileControlsOverlay
@onready var pause_menu: PauseMenu = $PauseMenu

var rewards: RunRewardFlow = null
var rat_services: RatServiceFlow = null
var story: StoryDirector = null
var demo_complete_screen: DemoCompleteScreen = null
## Opens the DevConsole Powers page pinned with the scene (the Power Test Arena does).
@export var open_power_panel: bool = false

var _player: PlayerBase = null
var _player2: PlayerBase = null
var _room_manager: RoomRunManager = null
var _boss_arena: BossArenaController = null
var _last_attacker_name: String = "The Trashbin"
var _last_attacker_id: String = ""
var _damage_by_source: Dictionary = {}
var _vent_prompt_seq: int = 0
var _cursor_state: int = -1 # -1 unset, 0 pointer, 1 aim, 2 hidden


func _ready() -> void:
	add_to_group(&"game_ui")
	GameSettings.load_once()
	hud.show_backdrop_preview = false
	hud.show_run_money()
	hud.hide_boss()
	hud.set_context_prompt("", "", false)
	hud.set_room_code(default_room_code)
	death_screen.visible = false
	var blackout := BlackoutOverlay.new()
	blackout.is_dark_here = func() -> bool:
		return _boss_arena != null or (_room_manager != null and not (_room_manager.is_in_hideout or _room_manager.is_in_field_forge or _room_manager.is_in_overgrown_garden))
	add_child(blackout)

	rewards = RunRewardFlow.new()
	rewards.name = "RunRewardFlow"
	add_child(rewards)
	rewards.screen_toggled.connect(func(open: bool) -> void:
		hud.visible = not open
		mobile_controls.set_suppressed(open))
	rat_services = RatServiceFlow.new()
	rat_services.name = "RatServiceFlow"
	add_child(rat_services)
	rat_services.prompt_changed.connect(_on_rat_prompt_changed)
	rat_services.screen_toggled.connect(_on_rat_screen_toggled)
	story = StoryDirector.new()
	story.name = "StoryDirector"
	add_child(story)
	story.screen_toggled.connect(func(open: bool) -> void:
		hud.visible = not open
		mobile_controls.set_suppressed(open))
	if open_power_panel:
		call_deferred(&"_open_dev_powers_page")

	if not death_screen.play_again_pressed.is_connected(_on_play_again_pressed):
		death_screen.play_again_pressed.connect(_on_play_again_pressed)
	if not death_screen.return_to_tree_pressed.is_connected(_on_return_to_tree_pressed):
		death_screen.return_to_tree_pressed.connect(_on_return_to_tree_pressed)
	if not death_screen.main_menu_pressed.is_connected(_on_main_menu_pressed):
		death_screen.main_menu_pressed.connect(_on_main_menu_pressed)
	demo_complete_screen = DemoCompleteScreen.new()
	demo_complete_screen.name = "DemoCompleteScreen"
	add_child(demo_complete_screen)
	demo_complete_screen.play_again_pressed.connect(_on_play_again_pressed)
	demo_complete_screen.return_to_tree_pressed.connect(_on_return_to_tree_pressed)
	demo_complete_screen.main_menu_pressed.connect(_on_main_menu_pressed)
	if mobile_controls != null:
		hud.set_mobile_layout(mobile_controls.uses_touch())
		mobile_controls.touch_mode_changed.connect(_on_touch_mode_changed)
		if not mobile_controls.dev_tools_toggled.is_connected(_on_mobile_dev_toggled):
			mobile_controls.dev_tools_toggled.connect(_on_mobile_dev_toggled)
	pause_menu.settings.bind_touch_controls(mobile_controls)
	pause_menu.may_open = func() -> bool: return not death_screen.visible and not (demo_complete_screen != null and demo_complete_screen.visible)
	pause_menu.leave_requested.connect(_on_return_to_tree_pressed)
	pause_menu.main_menu_requested.connect(_on_main_menu_pressed)
	hud.pause_pressed.connect(pause_menu.toggle_menu)

	call_deferred(&"_bind_scene_systems")


func _open_dev_powers_page() -> void:
	var boot := get_tree().root.get_node_or_null("DevBoot") if get_tree() != null else null
	if boot != null and boot.get(&"console") != null:
		var console: Node = boot.get(&"console")
		console.call(&"open_page", &"powers")
		console.call(&"set_pinned", true)


func _on_mobile_dev_toggled() -> void:
	var boot := get_tree().root.get_node_or_null("DevBoot") if get_tree() != null else null
	if boot != null and boot.get(&"console") != null:
		var console: Node = boot.get(&"console")
		if bool(console.get(&"is_open")):
			console.call(&"close_console")
		else:
			console.call(&"open_page", &"points")


## Time in the hub or in a menu is not part of the run.
func _process(delta: float) -> void:
	if (_room_manager != null or _is_boss_scene()) and not death_screen.visible and not (demo_complete_screen != null and demo_complete_screen.visible):
		RunStats.seconds += delta
		_run_shift_clock(delta)
	_update_mouse_cursor()


## The valve Shift Clock. Rat rooms and the boss are not on the clock, and neither is a room that is already won.
func _run_shift_clock(delta: float) -> void:
	if _room_manager == null or _room_manager.is_in_hideout or _room_manager.is_in_field_forge or _room_manager.is_in_overgrown_garden \
			or _room_manager.is_room_cleared():
		return
	var was_late := RunPressure.shift_left() <= 0.0
	var rust := RunPressure.tick(delta)
	if rust == 0:
		return
	var fault := RunRust.add(rust)
	if not was_late:
		hud.banner.announce("Shift Over", "Rust keeps rising until the next floor", RunPressure.COLOR, 2.0)
	_on_rust_gained(rust, fault)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_apply_cursor_state(0)


func _exit_tree() -> void:
	_apply_cursor_state(0)


func _update_mouse_cursor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var menu_open := (get_tree() != null and get_tree().paused) \
		or (pause_menu != null and pause_menu.visible) \
		or (death_screen != null and death_screen.visible) \
		or (demo_complete_screen != null and demo_complete_screen.visible) \
		or (story != null and story.is_open)
	if not menu_open and get_tree() != null:
		var boot := get_tree().root.get_node_or_null("DevBoot")
		if boot != null and boot.get(&"console") != null and bool((boot.get(&"console") as Node).get(&"is_open")):
			menu_open = true
	if menu_open:
		_apply_cursor_state(0)
		return
	if PlayerInputController.shows_joypad_hints(self, 0) and (mobile_controls == null or not mobile_controls.uses_touch()):
		_apply_cursor_state(2)
	else:
		_apply_cursor_state(1)


func _apply_cursor_state(next_state: int) -> void:
	if DisplayServer.get_name() == "headless" or _cursor_state == next_state:
		return
	_cursor_state = next_state
	match next_state:
		1:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Input.set_custom_mouse_cursor(CURSOR_AIM, Input.CURSOR_ARROW, CURSOR_AIM_HOTSPOT)
		2:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Input.set_custom_mouse_cursor(CURSOR_POINTER, Input.CURSOR_ARROW, CURSOR_POINTER_HOTSPOT)


func _is_boss_scene() -> bool:
	return _boss_arena != null


func _bind_scene_systems() -> void:
	_player = _resolve_node(player_path, &"player") as PlayerBase
	if _player != null:
		var all_players := CoopPlayerSpawner.ensure_coop_players(self, _player)
		hud.bind_player(_player)
		if mobile_controls != null:
			mobile_controls.bind_player(_player)
		if not _player.health.damaged.is_connected(_on_player_damaged):
			_player.health.damaged.connect(_on_player_damaged)
		if not _player.player_died.is_connected(_on_player_died):
			_player.player_died.connect(_on_player_died)
		if all_players.size() >= 2:
			_player2 = all_players[1]
			hud.bind_second_player(_player2)
			if not _player2.health.damaged.is_connected(_on_player_damaged):
				_player2.health.damaged.connect(_on_player_damaged)
			if not _player2.player_died.is_connected(_on_player_died):
				_player2.player_died.connect(_on_player_died)

	if not room_run_manager_path.is_empty():
		_room_manager = get_node_or_null(room_run_manager_path) as RoomRunManager
	elif get_parent() is RoomRunManager:
		_room_manager = get_parent() as RoomRunManager

	if _room_manager != null:
		if not _room_manager.room_loaded.is_connected(_on_room_loaded):
			_room_manager.room_loaded.connect(_on_room_loaded)
		if not _room_manager.wave_started.is_connected(_on_wave_started):
			_room_manager.wave_started.connect(_on_wave_started)
		if not _room_manager.room_cleared.is_connected(_on_room_cleared):
			_room_manager.room_cleared.connect(_on_room_cleared)
			_room_manager.ambush_started.connect(_on_ambush_started)
			_room_manager.ambush_won.connect(_on_ambush_won)
			_room_manager.collector_coming.connect(_on_collector_coming)
			_room_manager.collector_arrived.connect(_on_collector_arrived)
			_room_manager.collector_beaten.connect(_on_collector_beaten)
			_room_manager.chamber_entered.connect(_on_chamber_entered)
			_room_manager.rare_seed_found.connect(_on_rare_seed_found)
			_room_manager.rust_gained.connect(_on_rust_gained)
		if not _room_manager.hideout_entered.is_connected(_on_hideout_entered):
			_room_manager.hideout_entered.connect(_on_hideout_entered)
		if not _room_manager.field_forge_entered.is_connected(_on_field_forge_entered):
			_room_manager.field_forge_entered.connect(_on_field_forge_entered)
		if not _room_manager.overgrown_garden_entered.is_connected(_on_overgrown_garden_entered):
			_room_manager.overgrown_garden_entered.connect(_on_overgrown_garden_entered)
		if not _room_manager.narrow_vent_blocked.is_connected(_on_narrow_vent_blocked):
			_room_manager.narrow_vent_blocked.connect(_on_narrow_vent_blocked)
		if not _room_manager.blast_bulkhead_blocked.is_connected(_on_blast_bulkhead_blocked):
			_room_manager.blast_bulkhead_blocked.connect(_on_blast_bulkhead_blocked)
		if not _room_manager.broken_sluice_blocked.is_connected(_on_broken_sluice_blocked):
			_room_manager.broken_sluice_blocked.connect(_on_broken_sluice_blocked)
		rewards.room_manager = _room_manager
		story.watch_rooms(_room_manager)
		if _room_manager.current_room_index > 0:
			_on_room_loaded(_room_manager.current_room_index, _room_manager.current_room_scene, _room_manager.current_room_instance)
			if _room_manager.chamber != null:
				_on_chamber_entered(_room_manager.chamber)

	if not boss_arena_path.is_empty():
		_boss_arena = get_node_or_null(boss_arena_path) as BossArenaController
	elif get_parent() is BossArenaController:
		_boss_arena = get_parent() as BossArenaController

	if _room_manager == null:
		rewards.respawn_unclaimed()
	# In the hub there is no run to give up.
	pause_menu.show_leave(_room_manager != null or _is_boss_scene())

	if _boss_arena != null:
		hud.set_room_code(_boss_arena.get_floor_room_code())
		if not _boss_arena.boss_fight_started.is_connected(_on_boss_fight_started):
			_boss_arena.boss_fight_started.connect(_on_boss_fight_started)
		if not _boss_arena.boss_fight_completed.is_connected(_on_boss_fight_completed):
			_boss_arena.boss_fight_completed.connect(_on_boss_fight_completed)
		if not _boss_arena.demo_exit_reached.is_connected(_on_demo_exit_reached):
			_boss_arena.demo_exit_reached.connect(_on_demo_exit_reached)
		var active_boss := _boss_arena.get_boss_node()
		if active_boss != null:
			_on_boss_fight_started(active_boss)
	elif get_parent().scene_file_path == BASE_HUB_SCENE:
		story.on_hub_entered()


## Called when a player changes form mid-scene: drops the old body and binds the new one.
func rebind_player(old_player: PlayerBase, new_player: PlayerBase) -> void:
	if old_player == null or (old_player != _player and old_player != _player2):
		return
	new_player.health.damaged.connect(_on_player_damaged)
	new_player.player_died.connect(_on_player_died)
	if old_player == _player2:
		_player2 = new_player
		hud.bind_second_player(new_player)
		return
	_player = new_player
	hud.bind_player(new_player)
	if mobile_controls != null:
		mobile_controls.bind_player(new_player)


func _resolve_node(path: NodePath, fallback_group: StringName) -> Node:
	if not path.is_empty():
		var found := get_node_or_null(path)
		if found is PlayerSpawnMarker:
			var marker := found as PlayerSpawnMarker
			var spawned := PlayerForms.spawn_at_marker(
				marker,
				marker.get_parent(),
				marker.override_form_id,
				marker.player_index,
				marker.start_with_rebirth
			)
			return spawned if spawned != null else CoopPlayerSpawner.find_player_by_index(self, 0)
		if found != null:
			return found
	var group_node := get_tree().get_first_node_in_group(fallback_group)
	if group_node != null:
		return group_node
	if fallback_group == &"player":
		return CoopPlayerSpawner.find_player_by_index(self, 0)
	return null


func _on_room_loaded(room_index: int, _room_scene: PackedScene, _room_instance: Node3D) -> void:
	_vent_prompt_seq += 1
	hud.set_room_code(_get_room_code(room_index))
	hud.hide_boss()
	hud.banner.dismiss()
	hud.set_context_prompt("", "", false)
	var in_run := _room_manager.room_pool != null and _room_manager.room_pool.room_code.is_empty()
	hud.set_room_progress(room_index, _room_manager.get_rooms_before_boss() if in_run else 0)
	if in_run and room_index == 1:
		_announce_floor(_room_manager.get_floor_code())
	elif _room_manager.room_danger != &"":
		var danger: Dictionary = RoomDanger.INFO[_room_manager.room_danger]
		hud.banner.announce(UITokens.as_name(danger["title"]), danger["about"], RoomDanger.COLOR, 1.8)
	rewards.respawn_unclaimed()
	story.on_room_loaded(room_index)


func _announce_floor(code: String) -> void:
	hud.banner.announce(HudScreen.FLOOR_NAMES.get(code, code), "Floor %d" % code.right(2).to_int(), UITokens.TEXT_PRIMARY, 1.6)


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	var rm_idx := _room_manager.current_room_index if _room_manager != null else 1
	hud.set_room_code("%s · W%d/%d" % [_get_room_code(rm_idx), wave_index, total_waves])


func _get_room_code(room_index: int) -> String:
	if _room_manager == null:
		return "FL-01 · RM %02d" % room_index
	if _room_manager.room_pool != null and not _room_manager.room_pool.room_code.is_empty():
		return _room_manager.room_pool.room_code
	return "%s · RM %02d" % [_room_manager.get_floor_code(), room_index]


func _on_rust_gained(amount: int, fault: StringName) -> void:
	if is_instance_valid(_player):
		FloatingDamageNumber3D.spawn_text(get_parent(), _player.global_position + Vector3.UP * 2.3, "+%d RUST" % amount, RunRust.COLOR, 1.2)
	if fault == &"":
		return
	# The danger or the ambush has the banner first.
	await get_tree().create_timer(FAULT_BANNER_DELAY, false).timeout
	if RunRust.has(fault):
		UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.0)
		hud.banner.announce("Fault: " + UITokens.as_name(RunRust.INFO[fault]["title"]), RunRust.INFO[fault]["about"], RunRust.COLOR, 2.2)


func _on_chamber_entered(chamber: DungeonChamber) -> void:
	hud.set_room_code("%s · %s" % [_get_room_code(_room_manager.current_room_index), chamber.title.to_upper()])
	hud.banner.announce(chamber.title, chamber.about, Color(RoomExitDoor.COLOR_CHAMBER_UNLOCKED, 1.0), 2.0)
	_show_objective(chamber.objective)
	chamber.objective_changed.connect(_show_objective)
	chamber.clue_found.connect(_on_clue_found)


func _show_objective(text: String) -> void:
	hud.set_context_prompt("", text, not text.is_empty())


func _on_clue_found(clue: DungeonClue, _first_time: bool) -> void:
	hud.banner.announce(clue.title, clue.text, DungeonClue.COLOR, 3.2)


## RootFeats calls this when a feat is done.
func announce_weapon_root(root: StringName) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_OPEN, -3.0)
	hud.banner.announce("New Weapon Root", "%s  ·  the Mother Tree can grow it at home" % UITokens.as_name(WeaponRoots.INFO[root]["title"]), RootFeats.COLOR, 3.0)


func _on_rare_seed_found(tree: StringName) -> void:
	# What the seed came from has the banner first.
	await get_tree().create_timer(RARE_SEED_DELAY, false).timeout
	UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_OPEN, -3.0)
	hud.banner.announce("Rare Seed", "%s  ·  plant it beside the Mother Tree" % UITokens.as_name(Grove.INFO[tree]["title"]), Grove.INFO[tree]["color"], 3.0)


func _on_ambush_started() -> void:
	hud.banner.announce("Ambush", "They heard the glass", RoomDanger.COLOR, 1.4)
	hud.set_context_prompt("", "", false)


func _on_ambush_won(family: StringName) -> void:
	hud.banner.announce("Freed", "The plant gives you its strength", UITokens.ACCENT_VITAL_HP, 1.4)
	rewards.add_reward(family, RoomDanger.REWARD_LEVEL)
	hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR", true)


func _on_collector_coming() -> void:
	hud.banner.announce("Something Is Coming", "It is not one of theirs", CollectorHunt.COLOR, 1.6)
	hud.set_context_prompt("", "", false)
	UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.0)


func _on_collector_arrived(collector: CollectorEnemy) -> void:
	hud.bind_boss("The Collector", collector.health, [CollectorEnemy.RAGE_AT] as Array[float], ["IT RAGES"] as Array[String], "collector")
	var meeting := "MEETING %d" % (collector.stage + 1)
	hud.set_boss_note(meeting)
	collector.note_changed.connect(func(text: String) -> void: hud.set_boss_note(text if text != "" else meeting))
	hud.banner.announce("The Collector", CollectorHunt.GREETINGS[collector.stage], CollectorHunt.COLOR, 1.8)


func _on_collector_beaten(stage: int) -> void:
	hud.hide_boss()
	var is_over := stage >= CollectorHunt.LAST
	if is_over:
		rewards.add_reward(RunRewards.random_family(), CollectorHunt.LAST_REWARD_LEVEL)
	hud.banner.announce("The Hunt Is Over" if is_over else "Driven Off", CollectorHunt.LOSSES[stage], UITokens.ACCENT_VITAL_HP, 2.4)


func _on_room_cleared(_room_index: int) -> void:
	_vent_prompt_seq += 1
	hud.banner.announce("Room Cleared", "", UITokens.ACCENT_VITAL_HP, 0.9)
	if _room_manager != null and _room_manager.room_reward != &"":
		rewards.add_reward(_room_manager.room_reward, _room_manager.get_reward_level())
	if _room_manager != null and _room_manager.narrow_vent_door != null and _room_manager.narrow_vent_door.is_unlocked and _room_manager.is_player_sprout():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT OR ENTER NARROW VENT", true)
	elif _room_manager != null and _room_manager.blast_bulkhead_door != null and _room_manager.blast_bulkhead_door.is_unlocked and _room_manager.is_player_tank():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT OR BREAK BLAST BULKHEAD", true)
	elif _room_manager != null and _room_manager.broken_sluice_door != null and _room_manager.broken_sluice_door.is_unlocked and _room_manager.is_player_stalker():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT OR VAULT BROKEN SLUICE", true)
	elif _room_manager != null and _room_manager.is_final_room_before_boss():
		hud.set_context_prompt("MOVE", _room_manager.room_pool.final_exit_prompt, true)
	elif _room_manager != null and _room_manager.has_hideout_door_offered():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR · GOLD LEADS TO THE RATS", true)
	elif _room_manager != null and _room_manager.has_chamber_door_offered():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR · VIOLET LEADS TO THE %s" % _room_manager.room_pool.chamber_title, true)
	elif _room_manager != null and _room_manager.has_forge_door_offered():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR · EMBER LEADS TO THE FORGE", true)
	elif _room_manager != null and _room_manager.has_garden_door_offered():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR · EMERALD LEADS TO THE GARDEN", true)
	else:
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR", true)
	story.on_room_cleared()


func _on_narrow_vent_blocked(door: RoomExitDoor, _blocker: PlayerBase) -> void:
	if StoryState.is_on() and not StoryState.was_told(&"f1_vent_too_big"):
		await story.tell(StoryBeat.Moment.QUEST_EVENT, &"f1_vent_too_big")
	if not is_instance_valid(door) or _room_manager == null or not is_inside_tree():
		return
	var host := _room_manager.current_room_instance if _room_manager.current_room_instance != null else get_parent()
	FloatingDamageNumber3D.spawn_text(host, door.global_position + Vector3.UP * 2.0, "Too narrow — only The Sprout can fit.", Color("#FFC04D"), 1.05)
	_vent_prompt_seq += 1
	var seq := _vent_prompt_seq
	hud.set_context_prompt("", "TOO NARROW — ONLY THE SPROUT CAN FIT", true)
	await get_tree().create_timer(2.8).timeout
	if is_inside_tree() and seq == _vent_prompt_seq:
		hud.set_context_prompt("", "", false)


func _on_blast_bulkhead_blocked(door: RoomExitDoor, blocker: PlayerBase) -> void:
	var is_tank := blocker != null and blocker.stats != null and blocker.stats.form_id == PlayerForms.TANK
	if not is_tank and StoryState.is_on() and not StoryState.was_told(&"f1_bulkhead_too_thick"):
		await story.tell(StoryBeat.Moment.QUEST_EVENT, &"f1_bulkhead_too_thick")
	if not is_instance_valid(door) or _room_manager == null or not is_inside_tree():
		return
	var host := _room_manager.current_room_instance if _room_manager.current_room_instance != null else get_parent()
	var float_msg := "Hold Heavy Attack to shatter the plate!" if is_tank else "Too solid — only The Tank's charged heavy can shatter this."
	var prompt_msg := "HOLD HEAVY ATTACK TO SHATTER THE BLAST BULKHEAD" if is_tank else "TOO SOLID — ONLY THE TANK'S CHARGED HEAVY CAN SHATTER THIS"
	FloatingDamageNumber3D.spawn_text(host, door.global_position + Vector3.UP * 2.0, float_msg, Color("#FF8A3D"), 1.05)
	_vent_prompt_seq += 1
	var seq := _vent_prompt_seq
	hud.set_context_prompt("HEAVY" if is_tank else "", prompt_msg, true)
	await get_tree().create_timer(2.8).timeout
	if is_inside_tree() and seq == _vent_prompt_seq:
		hud.set_context_prompt("", "", false)


func _on_broken_sluice_blocked(door: RoomExitDoor, _blocker: PlayerBase) -> void:
	if StoryState.is_on() and not StoryState.was_told(&"f2_chasm_too_wide"):
		await story.tell(StoryBeat.Moment.QUEST_EVENT, &"f2_chasm_too_wide")
	if not is_instance_valid(door) or _room_manager == null or not is_inside_tree():
		return
	var host := _room_manager.current_room_instance if _room_manager.current_room_instance != null else get_parent()
	FloatingDamageNumber3D.spawn_text(host, door.global_position + Vector3.UP * 2.0, "Too wide — only The Bamboo Stalker can vault across.", Color("#5CF2A0"), 1.05)
	_vent_prompt_seq += 1
	var seq := _vent_prompt_seq
	hud.set_context_prompt("", "TOO WIDE — ONLY THE BAMBOO STALKER CAN VAULT ACROSS", true)
	await get_tree().create_timer(2.8).timeout
	if is_inside_tree() and seq == _vent_prompt_seq:
		hud.set_context_prompt("", "", false)


func _on_hideout_entered(_room_instance: Node3D) -> void:
	rat_services.start_visit()
	hud.banner.dismiss()
	var floor_code := _room_manager.get_floor_code() if _room_manager != null else "FL-01"
	hud.set_room_code("%s · RAT HIDEOUT" % floor_code)
	hud.hide_boss()
	rewards.respawn_unclaimed()
	_on_rat_prompt_changed(null)
	story.on_hideout_entered()


func _on_field_forge_entered(_room_instance: Node3D) -> void:
	rat_services.start_visit()
	hud.banner.dismiss()
	var floor_code := _room_manager.get_floor_code() if _room_manager != null else "FL-01"
	hud.set_room_code("%s · FIELD FORGE" % floor_code)
	hud.hide_boss()
	rewards.respawn_unclaimed()
	_on_rat_prompt_changed(null)


func _on_overgrown_garden_entered(_room_instance: Node3D) -> void:
	rat_services.start_visit()
	hud.banner.dismiss()
	var floor_code := _room_manager.get_floor_code() if _room_manager != null else "FL-02"
	hud.set_room_code("%s · OVERGROWN GARDEN" % floor_code)
	hud.hide_boss()
	rewards.respawn_unclaimed()
	_on_rat_prompt_changed(null)


func _on_touch_mode_changed(enabled: bool) -> void:
	hud.set_mobile_layout(enabled)
	if rat_services.get_prompt() != null:
		_on_rat_prompt_changed(rat_services.get_prompt())


func _on_rat_prompt_changed(rat: RatNpc) -> void:
	if rat != null:
		var touch := mobile_controls != null and mobile_controls.uses_touch()
		var button := "X" if PlayerInputController.shows_joypad_hints(self) else "E / ATTACK"
		hud.set_context_prompt(MobileControlsOverlay.TALK_CAPTION if touch else button, RatServiceFlow.INFO[rat.service]["prompt"], true)
	elif _room_manager != null and _room_manager.is_in_hideout:
		hud.set_context_prompt("MOVE", "SHOP, REST AND TRADE · EXIT TO CONTINUE", true)
	elif _room_manager != null and _room_manager.is_in_field_forge:
		hud.set_context_prompt("MOVE", "FORGE AN UPGRADE · EXIT TO CONTINUE", true)
	elif _room_manager != null and _room_manager.is_in_overgrown_garden:
		hud.set_context_prompt("MOVE", "TEND THE GREENHOUSE · EXIT TO CONTINUE", true)


func _on_rat_screen_toggled(open: bool) -> void:
	if mobile_controls != null:
		mobile_controls.set_suppressed(open)
	if open:
		if not rat_services.screen.cost_previewed.is_connected(_on_cost_previewed):
			rat_services.screen.cost_previewed.connect(_on_cost_previewed)
	else:
		hud.clear_trade_preview()


func _on_cost_previewed(scrap: int, seeds: int) -> void:
	hud.preview_trade_cost(scrap, seeds)


func _on_boss_fight_started(boss: EnemyBase) -> void:
	if boss == null or _boss_arena == null:
		return
	hud.set_room_code(_boss_arena.get_floor_room_code())
	_boss_arena.bind_hud(hud, boss)
	hud.banner.announce(_boss_arena.get_boss_title(), _boss_arena.get_boss_subtitle(), UITokens.ACCENT_LANTERN_GLOW)
	hud.set_context_prompt("", "", false)
	story.on_boss_met(boss)
	if RunPressure.level(RunPressure.BOILER) > 0 and not boss.has_node(^"BossSteam"):
		BossSteam.attach(boss)
	if SeedFilm.form_inside(StoryDirector.id_of(boss)) != &"":
		SeedFilm.prepare()


func _on_boss_fight_completed(boss: EnemyBase) -> void:
	if _boss_arena != null:
		hud.set_context_prompt("MOVE", _boss_arena.get_exit_prompt(), true)
		if _boss_arena.grants_post_boss_reward():
			# The freed plant never gives a level 1 power.
			rewards.add_reward(RunRewards.random_family(), 2)
	_give_boss_scrap(boss)


func _cleaned_note(cleaned: String) -> String:
	return "" if cleaned == "" else " · " + cleaned.to_lower()


## Every boss ends here.
func _give_boss_scrap(boss: EnemyBase) -> void:
	RunStats.bosses += 1
	var cleaned := RunRust.clean()
	RunStats.kills += 1
	hud.hide_boss()
	var salvage := BOSS_SCRAP
	if is_instance_valid(boss) and not boss.frees_plant:
		# Its plant already grows at home: what is left is a good machine to take apart.
		salvage += REPEAT_BOSS_SCRAP
		hud.banner.announce("Shut Down", "Good parts in this one" + _cleaned_note(cleaned), COLOR_SHUT_DOWN, 2.0)
	else:
		hud.banner.announce("Freed", "The plant inside can breathe again" + _cleaned_note(cleaned), UITokens.ACCENT_VITAL_HP, 2.0)
	var found := RunPowers.find_scrap(salvage)
	if is_instance_valid(boss):
		PickupDrop.spawn(get_parent(), boss.global_position, found)
	if StoryDirector.id_of(boss) == RunPressure.LAST_BOSS:
		_announce_win()
	var form := SeedFilm.form_inside(StoryDirector.id_of(boss)) # Asked before the story counts it as beaten.
	if form == &"":
		story.on_boss_beaten(boss)
		return
	# Nobody walks out before the seed is on its way.
	var doors := get_parent().find_children("*", "RoomExitDoor", true, false)
	for door: RoomExitDoor in doors:
		door.set_unlocked(false)
	await get_tree().create_timer(SEED_DELAY).timeout
	await story.on_boss_beaten(boss)
	await play_seed_film(form, boss)
	for door: RoomExitDoor in doors:
		door.set_unlocked(true)


## The whole run is won. Called before the story counts the boss as beaten.
func _announce_win() -> void:
	var is_first := not RunPressure.is_unlocked()
	var forms: Array[StringName] = []
	for each in CoopPlayerSpawner.get_all_players(self):
		if not each.stats.form_id in forms:
			forms.append(each.stats.form_id)
	var pressure := RunPressure.total()
	var paid := RunPressure.win(forms)
	if not is_first and paid == 0:
		return
	await get_tree().create_timer(FAULT_BANNER_DELAY, false).timeout
	if is_first:
		hud.banner.announce("The Gauge Is Yours", "A new valve board waits beside the way up, at home", RunPressure.COLOR, 3.2)
	else:
		hud.banner.announce("Won at Pressure %d" % pressure, "+%d seeds" % paid, RunPressure.COLOR, 3.2)


## Shows the form's seed on its way to the Mother Tree, wherever the players are.
func play_seed_film(form: StringName, boss: EnemyBase = null) -> void:
	while get_tree().paused:
		await get_tree().process_frame
	# The Harvester's wreck stays, with the plant still in its dome.
	if boss is HarvesterBoss and is_instance_valid(boss):
		await SeedFilm.play(self, form, boss.global_position, HARVESTER_WRECK)
		return
	var plant := get_parent().find_child("Bloom_Plant", true, false) as Node3D
	if plant == null or not plant.visible:
		plant = _player
	await SeedFilm.play(self, form, plant.global_position)


func _on_player_damaged(amount: float, hit_data: HitData) -> void:
	var attacker := "The Trashbin"
	_last_attacker_id = ""
	if hit_data != null and hit_data.source != null and is_instance_valid(hit_data.source):
		if hit_data.source is EnemyBase and (hit_data.source as EnemyBase).stats != null:
			attacker = (hit_data.source as EnemyBase).stats.display_name
		else:
			attacker = String(hit_data.source.name).capitalize()
		# Portraits are named after the folder of the scene.
		_last_attacker_id = hit_data.source.scene_file_path.get_base_dir().get_file()
	_last_attacker_name = attacker
	_damage_by_source[attacker] = float(_damage_by_source.get(attacker, 0.0)) + amount


func _on_player_died() -> void:
	if not _are_all_players_dead():
		hud.set_context_prompt("", "YOUR PARTNER IS DOWN · CLEAR THE ROOM TO REVIVE THEM", true)
		return
	if mobile_controls != null:
		mobile_controls.set_suppressed(true)
	# A thrown or left-over thing may have struck last; only characters have a portrait.
	await story.on_all_players_died(StringName(_last_attacker_id) if UITokens.portrait(_last_attacker_id) != null else &"")
	if mobile_controls != null:
		mobile_controls.set_suppressed(true)
	var nemesis_dmg := int(round(float(_damage_by_source.get(_last_attacker_name, 0.0))))
	death_screen.set_nemesis(_last_attacker_name, nemesis_dmg, _last_attacker_id)
	hud.visible = false
	death_screen.visible = true


func _on_demo_exit_reached() -> void:
	if demo_complete_screen == null:
		return
	if mobile_controls != null:
		mobile_controls.set_suppressed(true)
	hud.visible = false
	demo_complete_screen.visible = true


func _are_all_players_dead() -> bool:
	var players := CoopPlayerSpawner.get_all_players(self)
	if players.is_empty():
		return true
	for pt in players:
		if pt.health != null and not pt.health.is_dead:
			return false
	return true


func _transition_to_scene(scene_path: String) -> void:
	if get_tree() == null:
		return
	if not scene_path.is_empty() and ResourceLoader.exists(scene_path):
		var perf := get_tree().root.get_node_or_null("PerformanceDirector")
		if perf != null and perf.has_method(&"change_scene"):
			perf.call(&"change_scene", scene_path)
		else:
			get_tree().change_scene_to_file(scene_path)
	else:
		get_tree().reload_current_scene()


func _on_play_again_pressed() -> void:
	RunPowers.start_new_run()
	play_again_requested.emit(play_again_scene_path)
	if reload_on_return_to_tree:
		_transition_to_scene(play_again_scene_path)


func _on_return_to_tree_pressed() -> void:
	RunPowers.start_new_run()
	return_to_tree_requested.emit(return_to_tree_scene_path)
	if reload_on_return_to_tree:
		_transition_to_scene(return_to_tree_scene_path)


func _on_main_menu_pressed() -> void:
	RunPowers.start_new_run()
	main_menu_requested.emit(main_menu_scene_path)
	if reload_on_return_to_tree:
		_transition_to_scene(main_menu_scene_path)
