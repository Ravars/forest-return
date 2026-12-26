class_name GameUIController
extends Node
## The UI of every playable scene: binds the HUD, the pause menu, the rewards, the rats and the summary
## to the players, the room manager and the boss arenas.

signal play_again_requested(target_scene_path: String)
signal return_to_tree_requested(target_scene_path: String)
signal main_menu_requested(target_scene_path: String)

const BASE_HUB_SCENE := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const BOSS_SCRAP := 80
## The freed plant blooms and the words "Freed" are read before the seed leaves it.
const SEED_DELAY := 1.6
## How far it reaches to the front, and how high its dome is.
const HARVESTER_WRECK := Vector2(2.4, 2.3)
const MAIN_MENU_SCENE := "res://scenes/temp_playtest/playtest_main_menu.tscn"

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
@onready var dev_tools: DevToolsOverlay = $DevToolsOverlay
@onready var mobile_controls: MobileControlsOverlay = $MobileControlsOverlay
@onready var pause_menu: PauseMenu = $PauseMenu

var rewards: RunRewardFlow = null
var rat_services: RatServiceFlow = null
var power_panel: PowerTestPanel = null
var story: StoryDirector = null
var story_panel: StoryPanel = null
## Opens the F2 power panel with the scene (the Power Test Arena does).
@export var open_power_panel: bool = false

var _player: PlayerTank = null
var _player2: PlayerTank = null
var _room_manager: RoomRunManager = null
var _boss_arena: HarvesterBossArenaController = null
var _centipede_arena: ConduitCentipedeArenaController = null
var _sovereign_arena: SovereignGlasshouseArenaController = null
var _oasis_arena: OasisEngineArenaController = null
var _last_attacker_name: String = "The Trashbin"
var _last_attacker_id: String = ""
var _damage_by_source: Dictionary = {}


func _ready() -> void:
	GameSettings.load_once()
	hud.show_backdrop_preview = false
	hud.show_run_money()
	hud.hide_boss()
	hud.set_context_prompt("", "", false)
	hud.set_room_code(default_room_code)
	death_screen.visible = false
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
	power_panel = PowerTestPanel.new()
	power_panel.name = "PowerTestPanel"
	power_panel.rewards = rewards
	power_panel.open_on_start = open_power_panel
	add_child(power_panel)
	dev_tools.power_panel_requested.connect(power_panel.toggle)
	story = StoryDirector.new()
	story.name = "StoryDirector"
	add_child(story)
	story.screen_toggled.connect(func(open: bool) -> void:
		hud.visible = not open
		mobile_controls.set_suppressed(open))
	story_panel = StoryPanel.new()
	story_panel.name = "StoryPanel"
	story_panel.director = story
	add_child(story_panel)
	story_panel.film_requested.connect(play_seed_film)
	dev_tools.story_panel_requested.connect(story_panel.toggle)

	if not death_screen.play_again_pressed.is_connected(_on_play_again_pressed):
		death_screen.play_again_pressed.connect(_on_play_again_pressed)
	if not death_screen.return_to_tree_pressed.is_connected(_on_return_to_tree_pressed):
		death_screen.return_to_tree_pressed.connect(_on_return_to_tree_pressed)
	if not death_screen.main_menu_pressed.is_connected(_on_main_menu_pressed):
		death_screen.main_menu_pressed.connect(_on_main_menu_pressed)
	if mobile_controls != null:
		hud.set_mobile_layout(mobile_controls.uses_touch())
		mobile_controls.touch_mode_changed.connect(_on_touch_mode_changed)
		if dev_tools != null and not mobile_controls.dev_tools_toggled.is_connected(dev_tools.toggle):
			mobile_controls.dev_tools_toggled.connect(dev_tools.toggle)
	pause_menu.settings.bind_touch_controls(mobile_controls)
	pause_menu.may_open = func() -> bool: return not death_screen.visible
	pause_menu.leave_requested.connect(_on_return_to_tree_pressed)
	pause_menu.main_menu_requested.connect(_on_main_menu_pressed)
	hud.pause_pressed.connect(pause_menu.toggle_menu)

	call_deferred(&"_bind_scene_systems")


## Time in the hub or in a menu is not part of the run.
func _process(delta: float) -> void:
	if (_room_manager != null or _is_boss_scene()) and not death_screen.visible:
		RunStats.seconds += delta


func _is_boss_scene() -> bool:
	return _boss_arena != null or _centipede_arena != null or _sovereign_arena != null or _oasis_arena != null


func _bind_scene_systems() -> void:
	_player = _resolve_node(player_path, &"player") as PlayerTank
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
		if not _room_manager.hideout_entered.is_connected(_on_hideout_entered):
			_room_manager.hideout_entered.connect(_on_hideout_entered)
		rewards.room_manager = _room_manager
		story.watch_rooms(_room_manager)
		if _room_manager.current_room_index > 0:
			_on_room_loaded(_room_manager.current_room_index, _room_manager.current_room_scene, _room_manager.current_room_instance)

	if not boss_arena_path.is_empty():
		var arena_node := get_node_or_null(boss_arena_path)
		_boss_arena = arena_node as HarvesterBossArenaController
		_centipede_arena = arena_node as ConduitCentipedeArenaController
		_sovereign_arena = arena_node as SovereignGlasshouseArenaController
		_oasis_arena = arena_node as OasisEngineArenaController
	elif get_parent() is HarvesterBossArenaController:
		_boss_arena = get_parent() as HarvesterBossArenaController
	elif get_parent() is ConduitCentipedeArenaController:
		_centipede_arena = get_parent() as ConduitCentipedeArenaController

	if _room_manager == null:
		rewards.respawn_unclaimed()
	# In the hub there is no run to give up.
	pause_menu.show_leave(_room_manager != null or _is_boss_scene())

	if _boss_arena != null:
		hud.set_room_code("FL-01 · BOSS")
		if not _boss_arena.boss_fight_started.is_connected(_on_boss_fight_started):
			_boss_arena.boss_fight_started.connect(_on_boss_fight_started)
		if not _boss_arena.boss_fight_completed.is_connected(_on_boss_fight_completed):
			_boss_arena.boss_fight_completed.connect(_on_boss_fight_completed)
		if _boss_arena.boss != null:
			_on_boss_fight_started(_boss_arena.boss)
	elif _centipede_arena != null:
		hud.set_room_code("FL-02 · BOSS")
		if not _centipede_arena.boss_fight_started.is_connected(_on_centipede_boss_started):
			_centipede_arena.boss_fight_started.connect(_on_centipede_boss_started)
		if not _centipede_arena.boss_fight_completed.is_connected(_on_centipede_boss_completed):
			_centipede_arena.boss_fight_completed.connect(_on_centipede_boss_completed)
		if _centipede_arena.boss != null:
			_on_centipede_boss_started(_centipede_arena.boss)
	elif _sovereign_arena != null:
		hud.set_room_code("FL-03 · BOSS")
		if not _sovereign_arena.boss_fight_started.is_connected(_on_sovereign_boss_started):
			_sovereign_arena.boss_fight_started.connect(_on_sovereign_boss_started)
		if not _sovereign_arena.boss_fight_completed.is_connected(_on_sovereign_boss_completed):
			_sovereign_arena.boss_fight_completed.connect(_on_sovereign_boss_completed)
		if _sovereign_arena.boss != null:
			_on_sovereign_boss_started(_sovereign_arena.boss)
	elif _oasis_arena != null:
		hud.set_room_code("FL-04 · BOSS")
		if not _oasis_arena.boss_fight_started.is_connected(_on_oasis_boss_started):
			_oasis_arena.boss_fight_started.connect(_on_oasis_boss_started)
		if not _oasis_arena.boss_fight_completed.is_connected(_on_oasis_boss_completed):
			_oasis_arena.boss_fight_completed.connect(_on_oasis_boss_completed)
		if _oasis_arena.boss != null:
			_on_oasis_boss_started(_oasis_arena.boss)
	elif get_parent().scene_file_path == BASE_HUB_SCENE:
		story.on_hub_entered()


## Called when a player changes form mid-scene: drops the old body and binds the new one.
func rebind_player(old_player: PlayerTank, new_player: PlayerTank) -> void:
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
		if found != null:
			return found
	return get_tree().get_first_node_in_group(fallback_group)


func _on_room_loaded(room_index: int, _room_scene: PackedScene, _room_instance: Node3D) -> void:
	hud.set_room_code(_get_room_code(room_index))
	hud.hide_boss()
	hud.banner.dismiss()
	hud.set_context_prompt("", "", false)
	var in_run := _room_manager.room_pool != null and _room_manager.room_pool.room_code.is_empty()
	hud.set_room_progress(room_index, _room_manager.get_rooms_before_boss() if in_run else 0)
	if in_run and room_index == 1:
		_announce_floor(_room_manager.get_floor_code())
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


func _on_room_cleared(_room_index: int) -> void:
	hud.banner.announce("Room Cleared", "", UITokens.ACCENT_VITAL_HP, 0.9)
	if _room_manager != null and _room_manager.room_reward != &"":
		rewards.add_reward(_room_manager.room_reward)
	if _room_manager != null and _room_manager.is_final_room_before_boss():
		hud.set_context_prompt("MOVE", _room_manager.room_pool.final_exit_prompt, true)
	elif _room_manager != null and _room_manager.has_hideout_door_offered():
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR · GOLD LEADS TO THE RATS", true)
	else:
		hud.set_context_prompt("MOVE", "CHOOSE EXIT DOOR", true)
	story.on_room_cleared()


func _on_hideout_entered(_room_instance: Node3D) -> void:
	rat_services.start_visit()
	hud.banner.dismiss()
	var floor_code := _room_manager.get_floor_code() if _room_manager != null else "FL-01"
	hud.set_room_code("%s · RAT HIDEOUT" % floor_code)
	hud.hide_boss()
	rewards.respawn_unclaimed()
	_on_rat_prompt_changed(null)
	story.on_hideout_entered()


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


func _on_boss_fight_started(boss: HarvesterBoss) -> void:
	if boss == null:
		return
	hud.set_room_code("FL-01 · BOSS")
	hud.bind_boss("The Harvester", boss.health, [boss.boss_data.phase2_hp_ratio, boss.boss_data.frenzy_hp_ratio], ["Furnace open", "Meltdown"], "harvester")
	hud.banner.announce("The Harvester", "Furnace-mech of the Trashbin", UITokens.ACCENT_LANTERN_GLOW)
	hud.set_context_prompt("", "", false)
	story.on_boss_met(boss)
	if SeedFilm.form_inside(StoryDirector.id_of(boss)) != &"":
		SeedFilm.prepare()


func _on_boss_fight_completed(_boss: HarvesterBoss) -> void:
	hud.set_context_prompt("MOVE", "BOARD FLOOR 2 ELEVATOR", true)
	# The freed plant never gives a level 1 power.
	rewards.add_reward(RunRewards.random_family(), 2)
	_give_boss_scrap(_boss)


func _on_centipede_boss_started(boss: ConduitCentipedeBoss) -> void:
	if boss == null:
		return
	hud.set_room_code("FL-02 · BOSS")
	hud.bind_centipede(boss)
	hud.banner.announce("The Conduit-Centipede", "It lives in the pipes", UITokens.ACCENT_LANTERN_GLOW)
	hud.set_context_prompt("", "", false)
	story.on_boss_met(boss)
	if SeedFilm.form_inside(StoryDirector.id_of(boss)) != &"":
		SeedFilm.prepare()


## Every boss ends here.
func _give_boss_scrap(boss: EnemyBase) -> void:
	RunStats.bosses += 1
	RunStats.kills += 1
	hud.hide_boss()
	hud.banner.announce("Freed", "The plant inside can breathe again", UITokens.ACCENT_VITAL_HP, 2.0)
	var found := RunPowers.find_scrap(BOSS_SCRAP)
	if is_instance_valid(boss):
		PickupDrop.spawn(get_parent(), boss.global_position, found)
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


func _on_centipede_boss_completed(_boss: ConduitCentipedeBoss) -> void:
	_give_boss_scrap(_boss)
	hud.set_context_prompt("MOVE", "BOARD CONSERVATORY LIFT", true)


func _on_sovereign_boss_started(boss: SovereignGlasshouseBoss) -> void:
	if boss == null:
		return
	hud.bind_sovereign(boss)
	hud.banner.announce("The Sovereign Glasshouse", "Keeper of every caged flower", UITokens.ACCENT_LANTERN_GLOW)
	hud.set_context_prompt("", "", false)
	story.on_boss_met(boss)


func _on_sovereign_boss_completed(boss: SovereignGlasshouseBoss) -> void:
	_give_boss_scrap(boss)
	hud.set_context_prompt("MOVE", "RETURN TO THE MOTHER TREE", true)


func _on_oasis_boss_started(boss: OasisEngineBoss) -> void:
	if boss == null:
		return
	hud.bind_oasis(boss)
	hud.banner.announce("The Oasis Engine", "It drank the desert dry", UITokens.ACCENT_LANTERN_GLOW)
	hud.set_context_prompt("", "", false)
	story.on_boss_met(boss)


func _on_oasis_boss_completed(boss: OasisEngineBoss) -> void:
	_give_boss_scrap(boss)
	hud.set_context_prompt("MOVE", "RETURN TO THE MOTHER TREE", true)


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
