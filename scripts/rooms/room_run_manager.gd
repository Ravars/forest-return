class_name RoomRunManager
extends Node3D
## Hades-style room loop controller.
## Loads random rooms from a FloorRoomPool, delegates staggered multi-wave ceiling-drop
## encounters to RoomWaveDirector, unlocks exit doors once all waves are cleared,
## and transitions to the next random room when a door is chosen.

signal room_loaded(room_index: int, room_scene: PackedScene, room_instance: Node3D)
signal wave_started(wave_index: int, total_waves: int)
signal wave_cleared(wave_index: int, total_waves: int)
signal room_cleared(room_index: int)
## The seed of a rare tree, a Grove id. It is at home already.
signal rare_seed_found(tree: StringName)
signal door_selected(door: RoomExitDoor, next_room_index: int)
signal boss_transition_requested(boss_scene_path: String)
signal hideout_entered(room_instance: Node3D)
signal hideout_exited
signal field_forge_entered(room_instance: Node3D)
signal field_forge_exited
signal overgrown_garden_entered(room_instance: Node3D)
signal overgrown_garden_exited
## A big room to explore was loaded: a DungeonChamber runs it instead of the waves.
signal chamber_entered(chamber: DungeonChamber)
signal narrow_vent_blocked(door: RoomExitDoor, player: PlayerBase)
signal narrow_vent_entered(door: RoomExitDoor)
signal blast_bulkhead_blocked(door: RoomExitDoor, player: PlayerBase)
signal blast_bulkhead_entered(door: RoomExitDoor)
signal broken_sluice_blocked(door: RoomExitDoor, player: PlayerBase)
signal broken_sluice_entered(door: RoomExitDoor)
signal ambush_started
## `fault` is empty when the meter did not fill up.
signal rust_gained(amount: int, fault: StringName)
## The ambush of a broken cage is beaten; `family` is the plant that was inside.
signal ambush_won(family: StringName)
## The hunter of CollectorHunt: on its way, in the room, and beaten, for now or for good.
signal collector_coming
signal collector_arrived(collector: CollectorEnemy)
signal collector_beaten(stage: int)

const ROOM_CLEAR_SCRAP := 10
const PUP_RESCUE_SCENE := "res://scenes/rooms/floor1_pup_rescue.tscn"
const BLACKSMITH_RESCUE_SCENE := "res://scenes/rooms/floor1_blacksmith_rescue.tscn"
const GARDENER_RESCUE_SCENE := "res://scenes/rooms/floor2_gardener_rescue.tscn"
const FIELD_FORGE_SCENE := "res://scenes/rooms/floor1/room_special_field_forge.tscn"
const OVERGROWN_GARDEN_SCENE := "res://scenes/rooms/floor2/room_special_overgrown_garden.tscn"
const FORGE_DOOR_CHANCE := 0.35
const GARDEN_DOOR_CHANCE := 0.35
const CAGE_CHANCE := 0.25
## The way into the floor's big room shows up once: maybe earlier, and for sure after this room.
const CHAMBER_LAST_ROOM := 2
const CHAMBER_SCRAP := 35
## Clear of the doors and of the players when it rises.
const CAGE_DOOR_DISTANCE := 4.0
const CAGE_PLAYER_DISTANCE := 3.0
## Its bars must not stand in front of a reward.
const CAGE_POD_DISTANCE := 2.8
const COLLECTOR_SCENE := "res://scenes/enemies/collector/collector.tscn"
const COLLECTOR_BEAT := 1.3
const COLLECTOR_WARNING := 1.5
const COLLECTOR_DISTANCE := 4.5
const P0_QUEST_R1_DAMAGE_SCALE := 0.65
const COMPACTOR_SCENE := preload("res://scenes/enemies/compactor/compactor.tscn")
const SCRAP_ISOPOD_SCENE := preload("res://scenes/enemies/scrap_isopod/scrap_isopod.tscn")
const RoomTrapsScript := preload("res://scripts/environment/room_traps.gd")

@export var room_pool: FloorRoomPool
@export var player_path: NodePath
@export var auto_start_on_ready: bool = true
@export var auto_change_scene_to_boss: bool = true
@export var auto_change_scene_to_vent: bool = true

@onready var room_container: Node3D = $RoomContainer

var player: PlayerBase = null
var wave_director: RoomWaveDirector = null
var current_room_index: int = 0
var current_room_scene: PackedScene = null
var current_room_instance: Node3D = null
var current_encounter: RoomEncounterConfig = null
var active_enemies: Array[EnemyBase] = []
var active_doors: Array[RoomExitDoor] = []
var narrow_vent_door: RoomExitDoor = null
var blast_bulkhead_door: RoomExitDoor = null
var broken_sluice_door: RoomExitDoor = null
var is_in_hideout: bool = false
var is_in_field_forge: bool = false
var is_in_overgrown_garden: bool = false
var hideout_visits_this_floor: int = 0
var field_forge_visits_this_floor: int = 0
var overgrown_garden_visits_this_floor: int = 0

## What the current room gives when cleared: a RunRewards id, chosen by the door that led here.
var room_reward: StringName = &""
var _next_reward: StringName = &""
## The RoomDanger rule of the current room, or empty.
var room_danger: StringName = &""
var _next_danger: StringName = &""
## The big room we are in, or null.
var chamber: DungeonChamber = null
var _chamber_offered: bool = false
var active_cage: SealedCage = null
var cages_this_floor: int = 0
var _ambush_family: StringName = &"" # set while an ambush is on

var _is_room_cleared: bool = false
var _transitioning: bool = false
var _preloaded_next_room_path: String = ""
var _vent_offered_in_run: bool = false
var _bulkhead_offered_in_run: bool = false
var _sluice_offered_in_run: bool = false
enum Hunt { MAYBE, YES, NO }

var _hunt_asked := Hunt.MAYBE
var _hunt: EnemyCeilingDropSpawner = null # While the Collector is coming or here.
var _collector: CollectorEnemy = null
var _pup_quest_damage_source: RefCounted = RefCounted.new()


func _ready() -> void:
	if (room_pool != null and room_pool.resets_run_state) or (room_pool == null and get_floor_code() == "FL-01"):
		RunPowers.start_new_run()
	RunPressure.start_floor()
	player = PlayerForms.resolve_spawn(self, player_path)
	if player != null:
		CoopPlayerSpawner.ensure_coop_players(self, player)

	wave_director = RoomWaveDirector.new()
	wave_director.name = "RoomWaveDirector"
	add_child(wave_director)
	wave_director.wave_started.connect(_on_wave_started)
	wave_director.wave_cleared.connect(_on_wave_cleared)
	wave_director.enemy_spawned.connect(_on_wave_enemy_spawned)
	wave_director.all_waves_cleared.connect(_on_all_waves_cleared)

	if auto_start_on_ready and room_pool != null:
		call_deferred(&"load_next_random_room")


func load_next_random_room() -> void:
	if room_pool == null:
		push_error("RoomRunManager: No FloorRoomPool assigned.")
		return

	var next_scene: PackedScene = null
	if not _preloaded_next_room_path.is_empty() and (current_room_scene == null or _preloaded_next_room_path != current_room_scene.resource_path):
		next_scene = FloorRoomPool.load_scene_path(_preloaded_next_room_path)
		_preloaded_next_room_path = ""
	if next_scene == null:
		next_scene = room_pool.pick_random_room(current_room_scene)
	if next_scene == null:
		push_error("RoomRunManager: FloorRoomPool has no valid room scenes.")
		return

	load_room(next_scene, true)


## Re-rolls the current room to a different random room without advancing current_room_index.
func reroll_current_room() -> void:
	if room_pool == null:
		push_error("RoomRunManager: No FloorRoomPool assigned.")
		return

	var next_scene := room_pool.pick_random_room(current_room_scene)
	if next_scene == null:
		push_error("RoomRunManager: FloorRoomPool has no valid room scenes.")
		return

	load_room(next_scene, false)


## Advances to the next random room, or transitions to the Boss Fight after clearing rooms_before_boss.
## Returns true if transitioning to the Boss Fight.
func advance_room_or_boss() -> bool:
	if is_final_room_before_boss():
		var boss_path := room_pool.boss_scene_path
		RunPowers.snapshot_players_health(get_tree())
		boss_transition_requested.emit(boss_path)
		if auto_change_scene_to_boss and get_tree() != null:
			var perf := get_tree().root.get_node_or_null("PerformanceDirector")
			if perf != null and perf.has_method(&"change_scene"):
				perf.call_deferred(&"change_scene", boss_path)
			else:
				get_tree().call_deferred(&"change_scene_to_file", boss_path)
		return true
	load_next_random_room()
	return false


func load_room(room_scene: PackedScene, increment_index: bool = true) -> void:
	if room_scene == null:
		return
	if room_pool != null and not room_pool.chamber_scene_path.is_empty() and room_scene.resource_path == room_pool.chamber_scene_path:
		load_chamber_room(increment_index)
		return

	_transitioning = true
	is_in_hideout = false
	is_in_field_forge = false
	is_in_overgrown_garden = false
	PackPacing.reset()
	_clear_current_room()
	if _next_reward != &"":
		room_reward = _next_reward
		if room_reward == RunRewards.GRAFT:
			RunPowers.grafts_found += 1
	elif increment_index or room_reward == &"":
		room_reward = RunRewards.random_family()
	_next_reward = &""
	if increment_index:
		room_danger = _next_danger
	_next_danger = &""
	# Before the waves are made, so that a new Alarm already counts here.
	var has_risk := increment_index and room_danger != &""
	var fault := RunRust.add(RunRust.DANGER_DOOR) if has_risk else &""

	if increment_index or current_room_index <= 0:
		current_room_index += 1
	current_room_scene = room_scene
	current_room_instance = room_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)
	PlantExperiments.fill(current_room_instance)
	RoomTrapsScript.fill(current_room_instance, get_floor_code())

	_place_player_at_entry()
	if player is PlayerStalker:
		(player as PlayerStalker).grant_starting_joint_if_upgraded()
	_setup_exit_doors()

	if is_pup_quest_in_progress() and current_room_index == 1 and is_player_sprout():
		current_encounter = _build_p0_quest_room1_encounter()
		if player != null and player.health != null:
			player.health.set_damage_modifier(_pup_quest_damage_source, &"pup_quest_r1", P0_QUEST_R1_DAMAGE_SCALE)
	else:
		if player != null and player.health != null:
			player.health.clear_damage_modifier(_pup_quest_damage_source)
		current_encounter = room_pool.pick_random_encounter(current_encounter) if room_pool != null else null
	var encounter := RunRust.shape_encounter(RoomDanger.shape_encounter(current_encounter, room_danger))
	_transitioning = false
	room_loaded.emit(current_room_index, current_room_scene, current_room_instance)
	if has_risk:
		rust_gained.emit(RunRust.DANGER_DOOR, fault)
	_preload_upcoming_scene()

	# Configure multi-wave encounter (waits for player movement before Wave 1 drops from ceiling).
	wave_director.configure_room(current_room_instance, player, encounter, room_pool)


## Loads any specific room PackedScene for layout prototyping / walk-around preview.
## When spawn_enemies is false (or the room has no EnemySpawns yet, e.g. Stage 1 ground-only),
## combat waves are skipped and any exit doors unlock immediately.
func load_preview_room(room_scene: PackedScene, spawn_enemies: bool = false) -> void:
	if room_scene == null:
		return
	if spawn_enemies:
		load_room(room_scene, false)
		return

	_transitioning = true
	is_in_hideout = false
	is_in_field_forge = false
	is_in_overgrown_garden = false
	PackPacing.reset()
	_clear_current_room()

	current_room_scene = room_scene
	current_room_instance = room_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)
	_place_player_at_entry()
	_setup_exit_doors()
	_is_room_cleared = true
	for door in active_doors:
		if is_instance_valid(door):
			door.set_unlocked(true)
	_transitioning = false
	room_loaded.emit(current_room_index, current_room_scene, current_room_instance)


## Loads a safe Rat Village Hideout room without incrementing current_room_index.
## The exit is open at once. What the rats there sell, brew and trade is up to RatServiceFlow.
func load_hideout_room(override_scene: PackedScene = null) -> void:
	var hideout_scene := override_scene if override_scene != null else (room_pool.pick_random_hideout_room() if room_pool != null else null)
	if hideout_scene == null:
		load_next_random_room()
		return

	_transitioning = true
	_clear_current_room()

	is_in_hideout = true
	hideout_visits_this_floor += 1
	current_room_instance = hideout_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)

	_place_player_at_entry()
	if player is PlayerStalker:
		(player as PlayerStalker).grant_starting_joint_if_upgraded()
	_setup_exit_doors()

	_is_room_cleared = true
	for door in active_doors:
		if is_instance_valid(door):
			door.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
			door.set_unlocked(true)
	if is_instance_valid(narrow_vent_door):
		narrow_vent_door.set_unlocked(true)
	_roll_door_rewards()

	_transitioning = false
	hideout_entered.emit(current_room_instance)


## Loads the Blacksmith's Field Forge special room without incrementing current_room_index.
func load_field_forge_room(override_scene: PackedScene = null) -> void:
	var forge_scene := override_scene if override_scene != null else FloorRoomPool.load_scene_path(FIELD_FORGE_SCENE)
	if forge_scene == null:
		load_next_random_room()
		return

	_transitioning = true
	_clear_current_room()

	is_in_hideout = false
	is_in_field_forge = true
	field_forge_visits_this_floor += 1
	current_room_instance = forge_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)

	_place_player_at_entry()
	if player is PlayerStalker:
		(player as PlayerStalker).grant_starting_joint_if_upgraded()
	_setup_exit_doors()

	_is_room_cleared = true
	for door in active_doors:
		if is_instance_valid(door):
			door.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
			door.set_unlocked(true)
	_roll_door_rewards()

	_transitioning = false
	field_forge_entered.emit(current_room_instance)


## Loads the Gardener's Overgrown Greenhouse special room without incrementing current_room_index.
func load_overgrown_garden_room(override_scene: PackedScene = null) -> void:
	var garden_scene := override_scene if override_scene != null else FloorRoomPool.load_scene_path(OVERGROWN_GARDEN_SCENE)
	if garden_scene == null:
		load_next_random_room()
		return

	_transitioning = true
	_clear_current_room()

	is_in_hideout = false
	is_in_field_forge = false
	is_in_overgrown_garden = true
	overgrown_garden_visits_this_floor += 1
	current_room_instance = garden_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)

	_place_player_at_entry()
	if player is PlayerStalker:
		(player as PlayerStalker).grant_starting_joint_if_upgraded()
	_setup_exit_doors()

	_is_room_cleared = true
	for door in active_doors:
		if is_instance_valid(door):
			door.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
			door.set_unlocked(true)
	_roll_door_rewards()

	_transitioning = false
	overgrown_garden_entered.emit(current_room_instance)


## Loads the floor's big room. It counts as one of the rooms before the boss.
func load_chamber_room(increment_index: bool = true) -> void:
	var scene := FloorRoomPool.load_scene_path(room_pool.chamber_scene_path) if room_pool != null else null
	if scene == null:
		load_next_random_room()
		return

	_transitioning = true
	is_in_hideout = false
	is_in_field_forge = false
	is_in_overgrown_garden = false
	PackPacing.reset()
	_clear_current_room()
	room_reward = _next_reward if _next_reward != &"" else RunRewards.random_family()
	_next_reward = &""
	room_danger = &""
	_next_danger = &""
	_chamber_offered = true
	if player != null and player.health != null:
		player.health.clear_damage_modifier(_pup_quest_damage_source)
	if increment_index or current_room_index <= 0:
		current_room_index += 1
	current_room_scene = scene
	current_room_instance = scene.instantiate() as Node3D
	chamber = DungeonChamber.find_in(current_room_instance)
	# The director only hands the robots on, so that kills, scrap and rust count like everywhere else.
	chamber.enemy_spawned.connect(wave_director.enemy_spawned.emit)
	chamber.cleared.connect(_unlock_room_doors)
	chamber.clue_found.connect(func(_clue: DungeonClue, _first_time: bool) -> void: _find_rare_seed(Grove.HONEY_FIG))
	room_container.add_child(current_room_instance)
	FloorDrawOrder.apply(current_room_instance)
	PlantExperiments.fill(current_room_instance)
	RoomTrapsScript.fill(current_room_instance, get_floor_code())

	_place_player_at_entry()
	if player is PlayerStalker:
		(player as PlayerStalker).grant_starting_joint_if_upgraded()
	_setup_exit_doors()

	_transitioning = false
	room_loaded.emit(current_room_index, current_room_scene, current_room_instance)
	chamber_entered.emit(chamber)
	_preload_upcoming_scene()


func can_offer_chamber_door() -> bool:
	if _chamber_offered or room_pool == null or room_pool.chamber_scene_path.is_empty() or not room_pool.room_code.is_empty():
		return false
	# The rats' own doors come first, and there must be a plain door beside it.
	if narrow_vent_door != null or blast_bulkhead_door != null or broken_sluice_door != null or active_doors.size() < 2:
		return false
	return current_room_index <= CHAMBER_LAST_ROOM and not is_final_room_before_boss()


func has_chamber_door_offered() -> bool:
	return active_doors.any(func(d: RoomExitDoor) -> bool: return is_instance_valid(d) and d.destination == RoomExitDoor.DoorDestination.DUNGEON_CHAMBER)


func can_offer_hideout_door() -> bool:
	if is_in_hideout or is_in_field_forge or is_in_overgrown_garden or room_pool == null or is_final_room_before_boss():
		return false
	if not room_pool.has_hideout_rooms():
		return false
	if hideout_visits_this_floor >= room_pool.max_hideouts_per_floor:
		return false
	return active_doors.size() >= 2


## FORGE doors no longer appear in runs: the Blacksmith works permanently at his Anvil in the Base Level.
func can_offer_forge_door() -> bool:
	return false


func can_offer_garden_door() -> bool:
	if is_in_hideout or is_in_field_forge or is_in_overgrown_garden or room_pool == null or is_final_room_before_boss():
		return false
	if not room_pool.room_code.is_empty() or get_floor_code() == "FL-01":
		return false
	if StoryState.count(StoryState.RAT_GARDENER_RESCUED) == 0:
		return false
	if field_forge_visits_this_floor + overgrown_garden_visits_this_floor >= 1:
		return false
	return active_doors.size() >= 2


func has_forge_door_offered() -> bool:
	for door in active_doors:
		if is_instance_valid(door) and door.destination == RoomExitDoor.DoorDestination.FIELD_FORGE:
			return true
	return false


func has_garden_door_offered() -> bool:
	for door in active_doors:
		if is_instance_valid(door) and door.destination == RoomExitDoor.DoorDestination.OVERGROWN_GARDEN:
			return true
	return false


func force_offer_forge_door() -> RoomExitDoor:
	if active_doors.size() < 2:
		return null
	var door := active_doors[active_doors.size() - 1]
	if is_instance_valid(door):
		door.set_destination(RoomExitDoor.DoorDestination.FIELD_FORGE)
		door.show_sign(RoomExitDoor.FORGE_SIGN)
		return door
	return null


func force_offer_garden_door() -> RoomExitDoor:
	if active_doors.size() < 2:
		return null
	var door := active_doors[active_doors.size() - 1]
	if is_instance_valid(door):
		door.set_destination(RoomExitDoor.DoorDestination.OVERGROWN_GARDEN)
		door.show_sign(RoomExitDoor.GARDEN_SIGN)
		return door
	return null


func has_hideout_door_offered() -> bool:
	for door in active_doors:
		if is_instance_valid(door) and door.destination == RoomExitDoor.DoorDestination.RAT_HIDEOUT:
			return true
	return false


func force_offer_hideout_door() -> RoomExitDoor:
	if active_doors.size() < 2:
		return null
	var door := active_doors[active_doors.size() - 1]
	if is_instance_valid(door):
		door.set_destination(RoomExitDoor.DoorDestination.RAT_HIDEOUT)
		door.show_sign(RoomExitDoor.HIDEOUT_SIGN)
		return door
	return null


func get_floor_code() -> String:
	if room_pool != null and not room_pool.floor_code.is_empty():
		return room_pool.floor_code
	return "FL-01"


func get_rooms_before_boss() -> int:
	return room_pool.rooms_before_boss if room_pool != null else 5


func is_final_room_before_boss() -> bool:
	if room_pool == null or room_pool.boss_scene_path.is_empty():
		return false
	return current_room_index >= room_pool.rooms_before_boss


func is_room_cleared() -> bool:
	return _is_room_cleared


func is_pup_quest_in_progress() -> bool:
	return (
		room_pool != null
		and room_pool.room_code.is_empty()
		and get_floor_code() == "FL-01"
		and StoryState.count(StoryState.RAT_PUP_QUEST_ACTIVE) > 0
		and StoryState.count(StoryState.RAT_PUP_RESCUED) == 0
	)


func is_player_sprout() -> bool:
	return player != null and player.stats != null and player.stats.form_id == PlayerForms.SPROUT


func is_blacksmith_quest_in_progress() -> bool:
	return (
		room_pool != null
		and room_pool.room_code.is_empty()
		and get_floor_code() == "FL-01"
		and StoryState.count(StoryState.RAT_BLACKSMITH_QUEST_ACTIVE) > 0
		and StoryState.count(StoryState.RAT_BLACKSMITH_RESCUED) == 0
	)


func is_player_tank() -> bool:
	return player != null and player.stats != null and player.stats.form_id == PlayerForms.TANK


func is_gardener_quest_in_progress() -> bool:
	return (
		room_pool != null
		and room_pool.room_code.is_empty()
		and get_floor_code() == "FL-02"
		and StoryState.count(StoryState.RAT_GARDENER_QUEST_ACTIVE) > 0
		and StoryState.count(StoryState.RAT_GARDENER_RESCUED) == 0
	)


func is_player_stalker() -> bool:
	return player != null and player.stats != null and player.stats.form_id == PlayerForms.STALKER


func get_alive_enemy_count() -> int:
	if is_instance_valid(chamber):
		return chamber.get_alive_count()
	return wave_director.get_alive_or_dropping_count() if wave_director != null else 0


func force_win_current_room() -> void:
	if _hunt != null:
		if is_instance_valid(_collector):
			_collector.health.apply_damage(HitData.create(99999.0, HitData.HitStrength.HEAVY))
		else:
			_stop_hunt()
			_unlock_room_doors()
	elif is_instance_valid(chamber):
		chamber.force_clear()
	elif wave_director != null:
		_hunt_asked = Hunt.NO
		wave_director.force_clear_all_waves()
		_hunt_asked = Hunt.MAYBE
	else:
		_unlock_room_doors()


func _clear_current_room() -> void:
	if wave_director != null:
		wave_director.reset()
	_stop_hunt()
	active_enemies.clear()
	active_doors.clear()
	narrow_vent_door = null
	blast_bulkhead_door = null
	broken_sluice_door = null
	active_cage = null
	chamber = null
	_ambush_family = &""
	_is_room_cleared = false

	if current_room_instance != null and is_instance_valid(current_room_instance):
		current_room_instance.queue_free()
		current_room_instance = null

	for child in room_container.get_children():
		child.queue_free()


func _place_player_at_entry() -> void:
	if player == null or current_room_instance == null:
		return

	var entry := current_room_instance.get_node_or_null(^"InteriorSlots/EntryPoint") as Marker3D
	var spawn_pos := entry.global_position if entry != null else Vector3.ZERO
	CoopPlayerSpawner.revive_downed_players(self, 0.5)
	if player is PlayerBase:
		CoopPlayerSpawner.place_players_at(self, spawn_pos, Vector3.FORWARD)
	else:
		player.global_position = spawn_pos


func _setup_exit_doors() -> void:
	active_doors.clear()
	narrow_vent_door = null
	blast_bulkhead_door = null
	broken_sluice_door = null
	if current_room_instance == null:
		return

	var doors_root := current_room_instance.get_node_or_null(^"Doors")
	if doors_root == null:
		return

	for child in doors_root.get_children():
		if child is Marker3D and String(child.name).ends_with("_Marker"):
			if child.name == &"NarrowVent_Marker":
				continue
			var door := RoomExitDoor.new()
			door.name = String(child.name).trim_suffix("_Marker") + "_Trigger"
			door.door_id = StringName(String(child.name).trim_suffix("_Marker"))
			doors_root.add_child(door)
			door.global_transform = (child as Marker3D).global_transform
			door.set_unlocked(false)
			door.door_chosen.connect(_on_door_chosen)
			active_doors.append(door)

	if _should_spawn_vent_for_current_room():
		var vent := RoomExitDoor.new()
		vent.name = "NarrowVent_Trigger"
		vent.door_id = &"NarrowVent"
		doors_root.add_child(vent)
		vent.position = _place_narrow_vent_door(doors_root)
		vent.configure_narrow_vent()
		vent.set_unlocked(false)
		vent.door_blocked.connect(_on_narrow_vent_blocked)
		vent.door_chosen.connect(_on_narrow_vent_chosen)
		narrow_vent_door = vent

	if _should_spawn_bulkhead_for_current_room():
		var bulkhead := RoomExitDoor.new()
		bulkhead.name = "BlastBulkhead_Trigger"
		bulkhead.door_id = &"BlastBulkhead"
		doors_root.add_child(bulkhead)
		bulkhead.position = _place_narrow_vent_door(doors_root)
		bulkhead.configure_blast_bulkhead()
		bulkhead.set_unlocked(false)
		bulkhead.door_blocked.connect(_on_blast_bulkhead_blocked)
		bulkhead.door_chosen.connect(_on_blast_bulkhead_chosen)
		blast_bulkhead_door = bulkhead

	if _should_spawn_sluice_for_current_room():
		var sluice := RoomExitDoor.new()
		sluice.name = "BrokenSluice_Trigger"
		sluice.door_id = &"BrokenSluice"
		doors_root.add_child(sluice)
		sluice.position = _place_narrow_vent_door(doors_root)
		sluice.configure_broken_sluice()
		sluice.set_unlocked(false)
		sluice.door_blocked.connect(_on_broken_sluice_blocked)
		sluice.door_chosen.connect(_on_broken_sluice_chosen)
		broken_sluice_door = sluice


func _should_spawn_vent_for_current_room() -> bool:
	if not is_pup_quest_in_progress() or is_in_hideout or is_in_field_forge or is_in_overgrown_garden:
		return false
	if is_player_sprout():
		if current_room_index == 1:
			_vent_offered_in_run = true
			return true
		if current_room_index == 2:
			return true
		return false
	if current_room_index == 1:
		if randf() < 0.5:
			_vent_offered_in_run = true
			return true
		return false
	if current_room_index == 2 and not _vent_offered_in_run:
		_vent_offered_in_run = true
		return true
	return false


func _should_spawn_bulkhead_for_current_room() -> bool:
	if not is_blacksmith_quest_in_progress() or is_in_hideout or is_in_field_forge or is_in_overgrown_garden or narrow_vent_door != null:
		return false
	if is_player_tank():
		if current_room_index == 1:
			_bulkhead_offered_in_run = true
			return true
		if current_room_index == 2:
			return true
		return false
	if current_room_index == 1:
		if randf() < 0.5:
			_bulkhead_offered_in_run = true
			return true
		return false
	if current_room_index == 2 and not _bulkhead_offered_in_run:
		_bulkhead_offered_in_run = true
		return true
	return false


func _should_spawn_sluice_for_current_room() -> bool:
	if not is_gardener_quest_in_progress() or is_in_hideout or is_in_field_forge or is_in_overgrown_garden or narrow_vent_door != null or blast_bulkhead_door != null:
		return false
	if is_player_stalker():
		if current_room_index == 1:
			_sluice_offered_in_run = true
			return true
		if current_room_index == 2:
			return true
		return false
	if current_room_index == 1:
		if randf() < 0.5:
			_sluice_offered_in_run = true
			return true
		return false
	if current_room_index == 2 and not _sluice_offered_in_run:
		_sluice_offered_in_run = true
		return true
	return false


func _place_narrow_vent_door(doors_root: Node) -> Vector3:
	var explicit := doors_root.get_node_or_null(^"NarrowVent_Marker") as Marker3D
	if explicit != null:
		return explicit.position
	var door_a := doors_root.get_node_or_null(^"ExitDoor_A_Marker") as Marker3D
	var door_b := doors_root.get_node_or_null(^"ExitDoor_B_Marker") as Marker3D
	if door_a != null and door_b != null and absf(door_a.position.z - door_b.position.z) > 1.0:
		return Vector3(door_b.position.x - 4.0, 0.0, door_b.position.z)
	var room_base := current_room_instance as FloorRoomBase
	var wall_z := -(room_base.room_size.y * 0.5 - 1.1) if room_base != null else -7.0
	if room_base != null and room_base.room_size.y >= 38.0:
		return Vector3(-6.0, 0.0, wall_z)
	if current_room_instance.get_node_or_null(^"Animated/Bale_0") != null:
		var candidate_x := -6.0
		if door_a != null and absf(door_a.position.x - candidate_x) < 2.5:
			candidate_x = -10.0
		return Vector3(candidate_x, 0.0, wall_z)
	return Vector3(0.0, 0.0, wall_z)


func _build_p0_quest_room1_encounter() -> RoomEncounterConfig:
	var cfg := RoomEncounterConfig.new()
	cfg.encounter_name = "P0 Quest Room 1"

	var w1 := EnemyWaveConfig.new()
	w1.wave_name = "Wave 1"
	var w1_comp := EnemyWaveEntry.new()
	w1_comp.enemy_scene = COMPACTOR_SCENE
	w1_comp.min_count = 2
	w1_comp.max_count = 2
	w1_comp.stagger_delay = 0.35
	w1_comp.telegraph_duration = 0.7
	w1.entries = [w1_comp]

	var w2 := EnemyWaveConfig.new()
	w2.wave_name = "Wave 2"
	w2.delay_before_wave = 0.6
	var w2_comp := EnemyWaveEntry.new()
	w2_comp.enemy_scene = COMPACTOR_SCENE
	w2_comp.min_count = 1
	w2_comp.max_count = 1
	w2_comp.stagger_delay = 0.35
	w2_comp.telegraph_duration = 0.7
	var w2_iso := EnemyWaveEntry.new()
	w2_iso.enemy_scene = SCRAP_ISOPOD_SCENE
	w2_iso.min_count = 1
	w2_iso.max_count = 1
	w2_iso.stagger_delay = 0.35
	w2_iso.telegraph_duration = 0.7
	w2.entries = [w2_comp, w2_iso]

	cfg.waves = [w1, w2]
	return cfg


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	if current_room_instance != null and current_room_instance.has_method(&"on_wave_started"):
		current_room_instance.call(&"on_wave_started")
	wave_started.emit(wave_index, total_waves)


func _on_wave_cleared(wave_index: int, total_waves: int) -> void:
	wave_cleared.emit(wave_index, total_waves)


func _on_wave_enemy_spawned(enemy: EnemyBase) -> void:
	active_enemies.append(enemy)
	if _ambush_family == &"":
		RoomDanger.shape_enemy(enemy, room_danger)
	RunPressure.shape_enemy(enemy)
	enemy.died.connect(RunRust.leak)
	enemy.died.connect(_on_enemy_died)


## Only enemies of the waves carry scrap, so summoned ones cannot be farmed.
func _on_enemy_died(enemy: EnemyBase) -> void:
	RunStats.kills += 1
	var found := RunPowers.find_scrap(scrap_worth(enemy))
	if is_instance_valid(current_room_instance):
		PickupDrop.spawn(current_room_instance, enemy.global_position, found)


static func scrap_worth(enemy: EnemyBase) -> int:
	return 2 + roundi(enemy.stats.max_health / 20.0)


func _on_all_waves_cleared() -> void:
	if _transitioning:
		return
	if _ambush_family != &"":
		_end_ambush()
	elif _hunt_asked != Hunt.NO and (_hunt_asked == Hunt.YES or _rolls_hunt()):
		start_hunt()
	else:
		_unlock_room_doors()


func _rolls_hunt() -> bool:
	return chamber == null and room_danger == &"" and room_pool != null and room_pool.room_code.is_empty() \
		and not is_final_room_before_boss() and CollectorHunt.rolls(get_floor_code(), current_room_index)


## For the console: beats the waves and brings the Collector straight away.
func skip_to_hunt() -> void:
	_hunt_asked = Hunt.YES
	wave_director.force_clear_all_waves()
	_hunt_asked = Hunt.MAYBE


## The Collector drops into a room whose waves are beaten; the doors stay shut until it is, too.
func start_hunt() -> void:
	if _hunt != null or _is_room_cleared or current_room_instance == null:
		return
	CollectorHunt.came_this_run = true
	CollectorHunt.floor_code = get_floor_code()
	_hunt = EnemyCeilingDropSpawner.new()
	add_child(_hunt)
	_hunt.enemy_landed.connect(_on_collector_landed)
	var entry := EnemyWaveEntry.new()
	entry.telegraph_duration = COLLECTOR_WARNING
	entry.drop_height = 14.0
	collector_coming.emit()
	var hunt := _hunt
	await get_tree().create_timer(COLLECTOR_BEAT, false).timeout
	if hunt == _hunt and is_instance_valid(hunt):
		hunt.spawn_with_ceiling_drop(current_room_instance, load(COLLECTOR_SCENE), _find_hunt_spot(), entry)


## Open floor near the middle of the room, not on top of anybody.
func _find_hunt_spot() -> Vector3:
	var players := CoopPlayerSpawner.get_all_players(self)
	var best := Vector3.ZERO
	var best_rank := INF
	var spawns := current_room_instance.get_node_or_null(^"InteriorSlots/EnemySpawns")
	for spot: Node3D in (spawns.get_children() if spawns != null else []):
		var at := spot.global_position
		var crowded := players.any(func(p: PlayerBase) -> bool: return p.global_position.distance_to(at) < COLLECTOR_DISTANCE)
		var rank := at.distance_to(current_room_instance.global_position) + (100.0 if crowded else 0.0)
		if rank < best_rank:
			best = at
			best_rank = rank
	return best


func _on_collector_landed(enemy: EnemyBase) -> void:
	_collector = enemy as CollectorEnemy
	active_enemies.append(enemy)
	RunPressure.shape_enemy(enemy)
	enemy.sensor.set_target(player, true)
	StoryState.record(CollectorHunt.MET)
	StoryState.save()
	_collector.driven_off.connect(_end_hunt)
	_collector.died.connect(_end_hunt)
	collector_arrived.emit(_collector)


func _end_hunt(enemy: EnemyBase) -> void:
	var at := enemy.global_position
	var stage := _collector.stage
	_stop_hunt()
	PickupDrop.spawn(current_room_instance, at, RunPowers.find_scrap(CollectorHunt.SCRAP[stage]))
	RunPowers.find_seeds(CollectorHunt.SEEDS[stage])
	PickupDrop.spawn(current_room_instance, at + Vector3.UP * 0.8, CollectorHunt.SEEDS[stage], PickupDrop.Look.SEED)
	_unlock_room_doors()
	collector_beaten.emit(stage)


func _stop_hunt() -> void:
	if _hunt != null:
		_hunt.cancel_all()
		_hunt.queue_free()
	_hunt = null
	_collector = null


func _unlock_room_doors() -> void:
	if _is_room_cleared:
		return
	_is_room_cleared = true
	RoomTraps.shut_down(current_room_instance)
	if chamber != null or (wave_director != null and wave_director.total_waves > 0):
		RoomClearBeat.play(self)
	CoopPlayerSpawner.revive_downed_players(self, 0.5)
	for each in CoopPlayerSpawner.get_all_players(self):
		PlayerPowers.of(each).on_room_cleared()
	RunPowers.find_scrap(ROOM_CLEAR_SCRAP + (RoomDanger.SCRAP if room_danger != &"" else 0) + (CHAMBER_SCRAP if chamber != null else 0))

	var offer_chamber := can_offer_chamber_door() and (current_room_index >= CHAMBER_LAST_ROOM or randf() < room_pool.chamber_door_chance)
	_chamber_offered = _chamber_offered or offer_chamber
	var offer_hideout := not offer_chamber and can_offer_hideout_door() and _rolls_hideout()
	var hideout_door_idx := (active_doors.size() - 1) if offer_hideout else -1
	var special_dest := RoomExitDoor.DoorDestination.COMBAT_ROOM
	if offer_chamber:
		special_dest = RoomExitDoor.DoorDestination.DUNGEON_CHAMBER
	elif not offer_hideout:
		var special_pool: Array[RoomExitDoor.DoorDestination] = []
		if can_offer_forge_door():
			special_pool.append(RoomExitDoor.DoorDestination.FIELD_FORGE)
		if can_offer_garden_door():
			special_pool.append(RoomExitDoor.DoorDestination.OVERGROWN_GARDEN)
		if not special_pool.is_empty() and randf() < FORGE_DOOR_CHANCE:
			special_dest = special_pool.pick_random()
	var special_door_idx := (active_doors.size() - 1) if special_dest != RoomExitDoor.DoorDestination.COMBAT_ROOM else -1

	for i in range(active_doors.size()):
		var door := active_doors[i]
		if not is_instance_valid(door):
			continue
		if is_final_room_before_boss():
			door.set_destination(RoomExitDoor.DoorDestination.BOSS_ARENA)
		elif i == hideout_door_idx:
			door.set_destination(RoomExitDoor.DoorDestination.RAT_HIDEOUT)
		elif i == special_door_idx:
			door.set_destination(special_dest)
		else:
			door.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
		door.set_unlocked(true)
	if is_instance_valid(narrow_vent_door):
		narrow_vent_door.set_unlocked(true)
	if is_instance_valid(blast_bulkhead_door):
		blast_bulkhead_door.set_unlocked(true)
	if is_instance_valid(broken_sluice_door):
		broken_sluice_door.set_unlocked(true)
	_roll_door_rewards()

	RunStats.rooms += 1
	room_cleared.emit(current_room_index)
	if room_danger != &"" and get_floor_code() != "FL-01":
		_find_rare_seed(Grove.TAR_CYPRESS)
	if can_offer_cage() and randf() < CAGE_CHANCE:
		place_cage()


## Danger doors and cages wait until the player knows the game: not in the intro, and not in the first room.
func offers_risks() -> bool:
	if room_pool == null or not room_pool.room_code.is_empty() or is_player_sprout():
		return false
	return get_floor_code() != "FL-01" or current_room_index >= 2


## At least what the door promised.
func get_reward_level() -> int:
	return RoomDanger.REWARD_LEVEL if room_danger != &"" or chamber != null else 1


func can_offer_cage() -> bool:
	return offers_risks() and cages_this_floor == 0 and room_danger == &"" and wave_director.total_waves > 0 \
		and narrow_vent_door == null and blast_bulkhead_door == null and broken_sluice_door == null


## Puts a cage where robots landed before, which is always open floor. Null when no spot is free.
func place_cage() -> SealedCage:
	if current_room_instance == null or is_instance_valid(active_cage):
		return null
	var spawns := current_room_instance.get_node_or_null(^"InteriorSlots/EnemySpawns")
	if spawns == null:
		return null
	var players := CoopPlayerSpawner.get_all_players(self)
	var pods := get_tree().get_nodes_in_group(&"reward_pod")
	var best: Node3D = null
	for spot: Node3D in spawns.get_children():
		var free := active_doors.all(func(d: RoomExitDoor) -> bool: return d.global_position.distance_to(spot.global_position) >= CAGE_DOOR_DISTANCE) \
			and players.all(func(p: PlayerBase) -> bool: return p.global_position.distance_to(spot.global_position) >= CAGE_PLAYER_DISTANCE) \
			and pods.all(func(pod: Node3D) -> bool: return pod.global_position.distance_to(spot.global_position) >= CAGE_POD_DISTANCE)
		if free and (best == null or spot.global_position.length() < best.global_position.length()):
			best = spot
	if best == null:
		return null
	cages_this_floor += 1
	active_cage = SealedCage.new()
	active_cage.family = RunRewards.random_family()
	active_cage.position = current_room_instance.to_local(best.global_position)
	active_cage.broken.connect(_on_cage_broken)
	current_room_instance.add_child(active_cage)
	return active_cage


func _on_cage_broken(cage: SealedCage) -> void:
	active_cage = null
	if _transitioning or not _is_room_cleared:
		return
	# Set first: the robots of an ambush do not follow the room's own rule.
	_ambush_family = cage.family
	var fault := RunRust.add(RunRust.CAGE)
	rust_gained.emit(RunRust.CAGE, fault)
	if not wave_director.start_ambush(RunRust.shape_encounter(RoomDanger.build_ambush(current_encounter))):
		_ambush_family = &""
		ambush_won.emit(cage.family)
		return
	_is_room_cleared = false
	for door in active_doors:
		if is_instance_valid(door):
			door.set_unlocked(false)
	ambush_started.emit()


func _end_ambush() -> void:
	var family := _ambush_family
	_ambush_family = &""
	_is_room_cleared = true
	RoomClearBeat.play(self)
	CoopPlayerSpawner.revive_downed_players(self, 0.5)
	# The doors still lead where they did before.
	for door in active_doors:
		if is_instance_valid(door):
			door.set_unlocked(true)
	ambush_won.emit(family)
	_find_rare_seed(Grove.NEEDLE_PINE)


func _find_rare_seed(tree: StringName) -> void:
	# Without the hub, in tests and single rooms, there is nobody to keep it for.
	if player == null or not HubGarden.find_rare_seed(tree):
		return
	PickupDrop.spawn(current_room_instance, player.global_position + player.movement.get_forward() * 2.0 + Vector3.UP * 0.8, 1, PickupDrop.Look.SEED)
	rare_seed_found.emit(tree)


func _rolls_hideout() -> bool:
	if room_pool.hideout_door_chance <= 0.0:
		return false
	var last_chance := hideout_visits_this_floor == 0 and current_room_index == room_pool.rooms_before_boss - 1
	return last_chance or randf() < room_pool.hideout_door_chance


func _can_offer_graft() -> bool:
	if not RunPowers.graft_is_due(get_floor_code(), current_room_index + 1):
		return false
	return CoopPlayerSpawner.get_all_players(self).any(func(p: PlayerBase) -> bool:
		return not RunPowers.roll_grafts(p.player_index, p.stats.form_id).is_empty())


## Doors to another fight show what that room will give. Hideouts and the boss have their own look.
func _roll_door_rewards() -> void:
	var rewards := RunRewards.roll_for_doors(active_doors.size())
	var fights := range(active_doors.size()).filter(func(i: int) -> bool:
		return is_instance_valid(active_doors[i]) and active_doors[i].destination == RoomExitDoor.DoorDestination.COMBAT_ROOM)
	# Offered again at every choice until somebody takes it.
	if not fights.is_empty() and _can_offer_graft():
		rewards[fights.pick_random()] = RunRewards.GRAFT
	for i in range(active_doors.size()):
		var door := active_doors[i]
		if is_instance_valid(door):
			door.set_reward(rewards[i] if door.destination == RoomExitDoor.DoorDestination.COMBAT_ROOM else &"")
			if door.destination == RoomExitDoor.DoorDestination.RAT_HIDEOUT:
				door.show_sign(RoomExitDoor.HIDEOUT_SIGN)
			elif door.destination == RoomExitDoor.DoorDestination.FIELD_FORGE:
				door.show_sign(RoomExitDoor.FORGE_SIGN)
			elif door.destination == RoomExitDoor.DoorDestination.OVERGROWN_GARDEN:
				door.show_sign(RoomExitDoor.GARDEN_SIGN)
			elif door.destination == RoomExitDoor.DoorDestination.DUNGEON_CHAMBER:
				door.set_chamber(rewards[i] if RunRewards.is_power(rewards[i]) else RunRewards.random_family(), room_pool.chamber_title)
	# At most one danger door, so there is always a calmer way on.
	var risky := fights.filter(func(i: int) -> bool: return RunRewards.is_power(rewards[i]))
	if active_doors.size() > 1 and not risky.is_empty() and offers_risks() and randf() < RoomDanger.DOOR_CHANCE:
		active_doors[risky.pick_random()].set_danger(RoomDanger.pick())


func _on_door_chosen(door: RoomExitDoor) -> void:
	if _transitioning or not _is_room_cleared:
		return
	_transitioning = true
	_next_reward = door.reward_id if door != null else &""
	_next_danger = door.danger_id if door != null else &""

	if is_in_hideout:
		is_in_hideout = false
		hideout_exited.emit()
		door_selected.emit(door, current_room_index + 1)
		call_deferred(&"load_next_random_room")
		return

	if is_in_field_forge:
		is_in_field_forge = false
		field_forge_exited.emit()
		door_selected.emit(door, current_room_index + 1)
		call_deferred(&"load_next_random_room")
		return

	if is_in_overgrown_garden:
		is_in_overgrown_garden = false
		overgrown_garden_exited.emit()
		door_selected.emit(door, current_room_index + 1)
		call_deferred(&"load_next_random_room")
		return

	if door != null and door.destination == RoomExitDoor.DoorDestination.RAT_HIDEOUT:
		door_selected.emit(door, current_room_index)
		call_deferred(&"load_hideout_room")
		return

	if door != null and door.destination == RoomExitDoor.DoorDestination.FIELD_FORGE:
		door_selected.emit(door, current_room_index)
		call_deferred(&"load_field_forge_room")
		return

	if door != null and door.destination == RoomExitDoor.DoorDestination.OVERGROWN_GARDEN:
		door_selected.emit(door, current_room_index)
		call_deferred(&"load_overgrown_garden_room")
		return

	if door != null and door.destination == RoomExitDoor.DoorDestination.DUNGEON_CHAMBER:
		door_selected.emit(door, current_room_index + 1)
		call_deferred(&"load_chamber_room")
		return

	if is_final_room_before_boss():
		var boss_path := room_pool.boss_scene_path
		RunPowers.snapshot_players_health(get_tree())
		door_selected.emit(door, current_room_index + 1)
		boss_transition_requested.emit(boss_path)
		if auto_change_scene_to_boss and get_tree() != null:
			var perf := get_tree().root.get_node_or_null("PerformanceDirector")
			if perf != null and perf.has_method(&"change_scene"):
				perf.call_deferred(&"change_scene", boss_path)
			else:
				get_tree().call_deferred(&"change_scene_to_file", boss_path)
		return

	door_selected.emit(door, current_room_index + 1)
	call_deferred(&"load_next_random_room")


func _on_narrow_vent_blocked(door: RoomExitDoor, blocker: PlayerBase) -> void:
	narrow_vent_blocked.emit(door, blocker)


func _on_narrow_vent_chosen(door: RoomExitDoor) -> void:
	if _transitioning or not _is_room_cleared:
		return
	_transitioning = true
	RunPowers.snapshot_players_health(get_tree())
	narrow_vent_entered.emit(door)
	door_selected.emit(door, current_room_index)
	if auto_change_scene_to_vent and get_tree() != null:
		var perf := get_tree().root.get_node_or_null("PerformanceDirector")
		if perf != null and perf.has_method(&"change_scene"):
			perf.call_deferred(&"change_scene", PUP_RESCUE_SCENE)
		else:
			get_tree().call_deferred(&"change_scene_to_file", PUP_RESCUE_SCENE)


func _on_blast_bulkhead_blocked(door: RoomExitDoor, blocker: PlayerBase) -> void:
	blast_bulkhead_blocked.emit(door, blocker)


func _on_blast_bulkhead_chosen(door: RoomExitDoor) -> void:
	if _transitioning or not _is_room_cleared:
		return
	_transitioning = true
	RunPowers.snapshot_players_health(get_tree())
	blast_bulkhead_entered.emit(door)
	door_selected.emit(door, current_room_index)
	if auto_change_scene_to_vent and get_tree() != null:
		var perf := get_tree().root.get_node_or_null("PerformanceDirector")
		if perf != null and perf.has_method(&"change_scene"):
			perf.call_deferred(&"change_scene", BLACKSMITH_RESCUE_SCENE)
		else:
			get_tree().call_deferred(&"change_scene_to_file", BLACKSMITH_RESCUE_SCENE)


func _on_broken_sluice_blocked(door: RoomExitDoor, blocker: PlayerBase) -> void:
	broken_sluice_blocked.emit(door, blocker)


func _on_broken_sluice_chosen(door: RoomExitDoor) -> void:
	if _transitioning or not _is_room_cleared:
		return
	_transitioning = true
	RunPowers.snapshot_players_health(get_tree())
	broken_sluice_entered.emit(door)
	door_selected.emit(door, current_room_index)
	if auto_change_scene_to_vent and get_tree() != null:
		var perf := get_tree().root.get_node_or_null("PerformanceDirector")
		if perf != null and perf.has_method(&"change_scene"):
			perf.call_deferred(&"change_scene", GARDENER_RESCUE_SCENE)
		else:
			get_tree().call_deferred(&"change_scene_to_file", GARDENER_RESCUE_SCENE)


## Preloads the next room or boss arena on a background thread while the player fights in the current room.
func _preload_upcoming_scene() -> void:
	if room_pool == null or DisplayServer.get_name() == "headless":
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector") if get_tree() != null else null
	if is_final_room_before_boss():
		if not room_pool.boss_scene_path.is_empty() and perf != null and perf.has_method(&"preload_scene"):
			perf.call(&"preload_scene", room_pool.boss_scene_path)
		return
	if not room_pool.room_scene_paths.is_empty():
		var cur_path := current_room_scene.resource_path if current_room_scene != null else ""
		_preloaded_next_room_path = room_pool.pick_random_room_path(cur_path)
		if not _preloaded_next_room_path.is_empty() and perf != null and perf.has_method(&"preload_scene"):
			perf.call(&"preload_scene", _preloaded_next_room_path)
