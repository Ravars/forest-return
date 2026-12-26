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
signal door_selected(door: RoomExitDoor, next_room_index: int)
signal boss_transition_requested(boss_scene_path: String)
signal hideout_entered(room_instance: Node3D)
signal hideout_exited

const ROOM_CLEAR_SCRAP := 10

@export var room_pool: FloorRoomPool
@export var player_path: NodePath
@export var auto_start_on_ready: bool = true
@export var auto_change_scene_to_boss: bool = true

@onready var room_container: Node3D = $RoomContainer

var player: PlayerBase = null
var wave_director: RoomWaveDirector = null
var current_room_index: int = 0
var current_room_scene: PackedScene = null
var current_room_instance: Node3D = null
var current_encounter: RoomEncounterConfig = null
var active_enemies: Array[EnemyBase] = []
var active_doors: Array[RoomExitDoor] = []
var is_in_hideout: bool = false
var hideout_visits_this_floor: int = 0

## What the current room gives when cleared: a RunRewards id, chosen by the door that led here.
var room_reward: StringName = &""
var _next_reward: StringName = &""

var _is_room_cleared: bool = false
var _transitioning: bool = false
var _preloaded_next_room_path: String = ""


func _ready() -> void:
	if (room_pool != null and room_pool.resets_run_state) or (room_pool == null and get_floor_code() == "FL-01"):
		RunPowers.start_new_run()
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

	_transitioning = true
	is_in_hideout = false
	PackPacing.reset()
	_clear_current_room()
	if _next_reward != &"":
		room_reward = _next_reward
	elif increment_index or room_reward == &"":
		room_reward = RunRewards.random_family()
	_next_reward = &""

	if increment_index or current_room_index <= 0:
		current_room_index += 1
	current_room_scene = room_scene
	current_room_instance = room_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)
	PlantExperiments.fill(current_room_instance)

	_place_player_at_entry()
	_setup_exit_doors()

	current_encounter = room_pool.pick_random_encounter(current_encounter) if room_pool != null else null
	_transitioning = false
	room_loaded.emit(current_room_index, current_room_scene, current_room_instance)
	_preload_upcoming_scene()

	# Configure multi-wave encounter (waits for player movement before Wave 1 drops from ceiling).
	wave_director.configure_room(current_room_instance, player, current_encounter, room_pool)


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
	_setup_exit_doors()

	_is_room_cleared = true
	for door in active_doors:
		if is_instance_valid(door):
			door.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
			door.set_unlocked(true)
	_roll_door_rewards()

	_transitioning = false
	hideout_entered.emit(current_room_instance)


func can_offer_hideout_door() -> bool:
	if is_in_hideout or room_pool == null or is_final_room_before_boss():
		return false
	if not room_pool.has_hideout_rooms():
		return false
	if hideout_visits_this_floor >= room_pool.max_hideouts_per_floor:
		return false
	return active_doors.size() >= 2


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


func get_alive_enemy_count() -> int:
	return wave_director.get_alive_or_dropping_count() if wave_director != null else 0


func force_win_current_room() -> void:
	if wave_director != null:
		wave_director.force_clear_all_waves()
	else:
		_unlock_room_doors()


func _clear_current_room() -> void:
	if wave_director != null:
		wave_director.reset()
	active_enemies.clear()
	active_doors.clear()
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
	if current_room_instance == null:
		return

	var doors_root := current_room_instance.get_node_or_null(^"Doors")
	if doors_root == null:
		return

	for child in doors_root.get_children():
		if child is Marker3D and String(child.name).ends_with("_Marker"):
			var door := RoomExitDoor.new()
			door.name = String(child.name).trim_suffix("_Marker") + "_Trigger"
			door.door_id = StringName(String(child.name).trim_suffix("_Marker"))
			doors_root.add_child(door)
			door.global_transform = (child as Marker3D).global_transform
			door.set_unlocked(false)
			door.door_chosen.connect(_on_door_chosen)
			active_doors.append(door)


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	if current_room_instance != null and current_room_instance.has_method(&"on_wave_started"):
		current_room_instance.call(&"on_wave_started")
	wave_started.emit(wave_index, total_waves)


func _on_wave_cleared(wave_index: int, total_waves: int) -> void:
	wave_cleared.emit(wave_index, total_waves)


func _on_wave_enemy_spawned(enemy: EnemyBase) -> void:
	active_enemies.append(enemy)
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
	_unlock_room_doors()


func _unlock_room_doors() -> void:
	if _is_room_cleared:
		return
	_is_room_cleared = true
	CoopPlayerSpawner.revive_downed_players(self, 0.5)
	RunPowers.find_scrap(ROOM_CLEAR_SCRAP)

	var offer_hideout := can_offer_hideout_door() and _rolls_hideout()
	var hideout_door_idx := (active_doors.size() - 1) if offer_hideout else -1

	for i in range(active_doors.size()):
		var door := active_doors[i]
		if not is_instance_valid(door):
			continue
		if is_final_room_before_boss():
			door.set_destination(RoomExitDoor.DoorDestination.BOSS_ARENA)
		elif i == hideout_door_idx:
			door.set_destination(RoomExitDoor.DoorDestination.RAT_HIDEOUT)
		else:
			door.set_destination(RoomExitDoor.DoorDestination.COMBAT_ROOM)
		door.set_unlocked(true)
	_roll_door_rewards()

	RunStats.rooms += 1
	room_cleared.emit(current_room_index)


func _rolls_hideout() -> bool:
	if room_pool.hideout_door_chance <= 0.0:
		return false
	var last_chance := hideout_visits_this_floor == 0 and current_room_index == room_pool.rooms_before_boss - 1
	return last_chance or randf() < room_pool.hideout_door_chance


## Doors to another fight show what that room will give. Hideouts and the boss have their own look.
func _roll_door_rewards() -> void:
	var rewards := RunRewards.roll_for_doors(active_doors.size())
	for i in range(active_doors.size()):
		var door := active_doors[i]
		if is_instance_valid(door):
			door.set_reward(rewards[i] if door.destination == RoomExitDoor.DoorDestination.COMBAT_ROOM else &"")
			if door.destination == RoomExitDoor.DoorDestination.RAT_HIDEOUT:
				door.show_sign(RoomExitDoor.HIDEOUT_SIGN)


func _on_door_chosen(door: RoomExitDoor) -> void:
	if _transitioning or not _is_room_cleared:
		return
	_transitioning = true
	_next_reward = door.reward_id if door != null else &""

	if is_in_hideout:
		is_in_hideout = false
		hideout_exited.emit()
		door_selected.emit(door, current_room_index + 1)
		call_deferred(&"load_next_random_room")
		return

	if door != null and door.destination == RoomExitDoor.DoorDestination.RAT_HIDEOUT:
		door_selected.emit(door, current_room_index)
		call_deferred(&"load_hideout_room")
		return

	if is_final_room_before_boss():
		var boss_path := room_pool.boss_scene_path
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
