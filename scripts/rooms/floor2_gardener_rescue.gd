class_name Floor2GardenerRescue
extends Node3D
## Controller for the Floor 2 Rat Gardener Rescue chamber reached via the Broken Sluice.
## Spawns The Bamboo Stalker (P3), runs a 2-wave Hydroponics encounter, unlocks the 3-hit
## GlassClamp barricade, frees the Gardener (recording `rat_gardener_rescued` and playing
## `f2_gardener_freed.tres`), and opens the DropChute back to `base_level.tscn`.

signal encounter_cleared
signal gardener_freed
signal drop_chute_opened
signal returning_to_hub(target_scene_path: String)

const HUB_SCENE_PATH := "res://scenes/rooms/base_level.tscn"
const GARDENER_FREED_BEAT := preload("res://resources/story/f2_gardener_freed.tres")
const DROP_CHUTE_ICON := preload("res://assets/ui/icon_ui_door.svg")

@export var encounter: RoomEncounterConfig = preload("res://resources/rooms/encounters/f2_encounter_gardener_rescue.tres")
@export var auto_change_scene_to_hub: bool = true

@onready var ui: GameUIController = $GameUI
@onready var barricade: ScrapBarricade = $Alcove/GlassClamp
@onready var gardener: RatNpc = $Alcove/Gardener
@onready var drop_chute: RoomExitDoor = $Alcove/DropChute
@onready var _camera: IsometricFollowCamera = $IsometricCamera

var player: PlayerBase = null
var wave_director: RoomWaveDirector = null
var _leaving: bool = false


func _ready() -> void:
	player = PlayerForms.resolve_spawn(self, ^"PlayerSpawn")
	if player != null:
		CoopPlayerSpawner.ensure_coop_players(self, player)
	if _camera != null and player != null:
		_camera.set_target(player)

	wave_director = RoomWaveDirector.new()
	wave_director.name = "RoomWaveDirector"
	add_child(wave_director)
	wave_director.enemy_spawned.connect(_on_enemy_spawned)
	wave_director.all_waves_cleared.connect(_on_all_waves_cleared)
	wave_director.configure_room(self, player, encounter)

	if barricade != null:
		barricade.broken.connect(_on_barricade_broken, CONNECT_ONE_SHOT)

	if drop_chute != null:
		drop_chute.set_unlocked(false)
		drop_chute.show_sign({})
		drop_chute.door_chosen.connect(_on_drop_chute_entered)

	call_deferred(&"_setup_ui")


func _setup_ui() -> void:
	if ui == null:
		return
	ui.pause_menu.show_leave(true)
	ui.hud.set_room_code("FL-02 · BROKEN SLUICE")
	ui.hud.set_room_progress(0, 0)
	ui.hud.banner.announce("The Broken Sluice", "Clear the hydro wardens and break the glass clamps", Color("#5CF2A0"), 2.4)


func force_clear_enemies() -> void:
	if wave_director != null:
		wave_director.force_clear_all_waves()


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	if enemy != null and not enemy.died.is_connected(_on_enemy_died):
		enemy.died.connect(_on_enemy_died)


func _on_enemy_died(enemy: EnemyBase) -> void:
	if enemy == null:
		return
	StoryState.record(StoryState.KILLS, StoryDirector.id_of(enemy))
	RunStats.kills += 1
	var max_hp := enemy.stats.max_health if enemy.stats != null else 40.0
	var found := RunPowers.find_scrap(2 + roundi(max_hp / 20.0))
	if is_inside_tree():
		PickupDrop.spawn(self, enemy.global_position, found)


func _on_all_waves_cleared() -> void:
	if barricade != null:
		barricade.unlock()
	encounter_cleared.emit()
	if ui != null and ui.hud != null:
		ui.hud.set_context_prompt("ATTACK", "BREAK THE GLASS CLAMPS (3 HITS)", true)


func _on_barricade_broken() -> void:
	if StoryState.count(StoryState.RAT_GARDENER_RESCUED) == 0:
		StoryState.record(StoryState.RAT_GARDENER_RESCUED)
		StoryState.save()

	if ui != null and ui.story != null:
		await ui.story.play(GARDENER_FREED_BEAT)

	if gardener != null:
		gardener.thank()

	if drop_chute != null:
		drop_chute.set_unlocked(true)
		drop_chute.show_sign({
			"title": "DROP-CHUTE · TO TREE",
			"color": Color("#5CF2A0"),
			"icon": DROP_CHUTE_ICON,
		})

	gardener_freed.emit()
	drop_chute_opened.emit()
	if ui != null and ui.hud != null:
		ui.hud.set_context_prompt("MOVE", "RETURN TO THE MOTHER TREE", true)


func _on_drop_chute_entered(_door: RoomExitDoor) -> void:
	if _leaving:
		return
	_leaving = true
	RunStats.rooms += 1
	returning_to_hub.emit(HUB_SCENE_PATH)
	if auto_change_scene_to_hub and get_tree() != null:
		var perf := get_tree().root.get_node_or_null("PerformanceDirector")
		if perf != null and perf.has_method(&"change_scene"):
			perf.call_deferred(&"change_scene", HUB_SCENE_PATH)
		else:
			get_tree().call_deferred(&"change_scene_to_file", HUB_SCENE_PATH)
