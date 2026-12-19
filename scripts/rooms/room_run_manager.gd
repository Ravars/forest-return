class_name RoomRunManager
extends Node3D
## Hades-style room loop controller.
## Loads random rooms from a FloorRoomPool, spawns encounters, unlocks exit doors
## when all enemies are defeated, and transitions to the next random room when a door is chosen.
## Future hook: connect `door_selected` to insert a reward selection step before loading next room.

signal room_loaded(room_index: int, room_scene: PackedScene, room_instance: Node3D)
signal room_cleared(room_index: int)
signal door_selected(door: RoomExitDoor, next_room_index: int)

@export var room_pool: FloorRoomPool
@export var player_path: NodePath
@export var auto_start_on_ready: bool = true

@onready var room_container: Node3D = $RoomContainer

var player: Node3D = null
var current_room_index: int = 0
var current_room_scene: PackedScene = null
var current_room_instance: Node3D = null
var active_enemies: Array[EnemyBase] = []
var active_doors: Array[RoomExitDoor] = []

var _alive_enemy_count: int = 0
var _is_room_cleared: bool = false
var _transitioning: bool = false


func _ready() -> void:
	if not player_path.is_empty():
		player = get_node_or_null(player_path) as Node3D
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Node3D

	if auto_start_on_ready and room_pool != null:
		call_deferred(&"load_next_random_room")


func load_next_random_room() -> void:
	if room_pool == null:
		push_error("RoomRunManager: No FloorRoomPool assigned.")
		return

	var next_scene := room_pool.pick_random_room(current_room_scene)
	if next_scene == null:
		push_error("RoomRunManager: FloorRoomPool has no valid room scenes.")
		return

	load_room(next_scene)


func load_room(room_scene: PackedScene) -> void:
	if room_scene == null:
		return

	_transitioning = true
	_clear_current_room()

	current_room_index += 1
	current_room_scene = room_scene
	current_room_instance = room_scene.instantiate() as Node3D
	room_container.add_child(current_room_instance)

	_place_player_at_entry()
	_setup_exit_doors()
	_spawn_room_enemies()

	_transitioning = false
	room_loaded.emit(current_room_index, current_room_scene, current_room_instance)

	# If a room has no enemy spawns configured, unlock doors immediately.
	if _alive_enemy_count <= 0:
		_unlock_room_doors()


func is_room_cleared() -> bool:
	return _is_room_cleared


func get_alive_enemy_count() -> int:
	return _alive_enemy_count


func _clear_current_room() -> void:
	active_enemies.clear()
	active_doors.clear()
	_alive_enemy_count = 0
	_is_room_cleared = false

	if current_room_instance != null and is_instance_valid(current_room_instance):
		current_room_instance.queue_free()
		current_room_instance = null

	# Clean up any stray child nodes in RoomContainer (e.g. puddles/projectiles).
	for child in room_container.get_children():
		child.queue_free()


func _place_player_at_entry() -> void:
	if player == null or current_room_instance == null:
		return

	var entry := current_room_instance.get_node_or_null(^"InteriorSlots/EntryPoint") as Marker3D
	var spawn_pos := entry.global_position if entry != null else Vector3.ZERO
	player.global_position = spawn_pos

	if player is PlayerTank:
		var tank := player as PlayerTank
		tank.movement.halt_immediately()
		tank.movement.snap_face_direction(Vector3.FORWARD)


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


func _spawn_room_enemies() -> void:
	active_enemies.clear()
	_alive_enemy_count = 0
	if current_room_instance == null or room_pool == null or room_pool.enemy_pool.is_empty():
		return

	var spawns_root := current_room_instance.get_node_or_null(^"InteriorSlots/EnemySpawns")
	if spawns_root == null:
		return

	var spawn_markers: Array[Marker3D] = []
	for child in spawns_root.get_children():
		if child is Marker3D:
			spawn_markers.append(child as Marker3D)

	if spawn_markers.is_empty():
		return

	spawn_markers.shuffle()
	var target_count := randi_range(room_pool.min_enemies_per_room, room_pool.max_enemies_per_room)
	target_count = clampi(target_count, 1, spawn_markers.size())

	for i in range(target_count):
		var enemy_scene := room_pool.pick_random_enemy()
		if enemy_scene == null:
			continue
		var enemy := enemy_scene.instantiate() as EnemyBase
		if enemy == null:
			continue
		current_room_instance.add_child(enemy)
		enemy.global_position = spawn_markers[i].global_position
		enemy.died.connect(_on_enemy_died)
		active_enemies.append(enemy)
		_alive_enemy_count += 1


func _on_enemy_died(_enemy: EnemyBase) -> void:
	if _is_room_cleared or _transitioning:
		return
	_alive_enemy_count = maxi(_alive_enemy_count - 1, 0)
	if _alive_enemy_count <= 0:
		_unlock_room_doors()


func _unlock_room_doors() -> void:
	if _is_room_cleared:
		return
	_is_room_cleared = true
	for door in active_doors:
		if is_instance_valid(door):
			door.set_unlocked(true)
	room_cleared.emit(current_room_index)


func _on_door_chosen(door: RoomExitDoor) -> void:
	if _transitioning or not _is_room_cleared:
		return
	_transitioning = true
	door_selected.emit(door, current_room_index + 1)
	# For now move directly to the next random room.
	# In the future, pause here for reward selection before calling load_next_random_room().
	call_deferred(&"load_next_random_room")
