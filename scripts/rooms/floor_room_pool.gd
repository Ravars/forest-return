class_name FloorRoomPool
extends Resource
## Balancing Resource defining the random room pool and enemy encounter pool for a Floor.

@export_group("Rooms")
@export var room_scenes: Array[PackedScene] = []
@export var avoid_repeating_last_room: bool = true

@export_group("Encounters")
## Resource-based multi-wave encounter presets (2-3 balanced waves per room).
@export var encounter_pool: Array[RoomEncounterConfig] = []
## Fallback flat enemy pool if encounter_pool is empty.
@export var enemy_pool: Array[PackedScene] = []
@export_range(1, 10, 1) var min_enemies_per_room: int = 3
@export_range(1, 12, 1) var max_enemies_per_room: int = 5


func pick_random_encounter(exclude_encounter: RoomEncounterConfig = null) -> RoomEncounterConfig:
	if encounter_pool.is_empty():
		return null
	if encounter_pool.size() == 1:
		return encounter_pool[0]

	var candidates: Array[RoomEncounterConfig] = []
	for enc in encounter_pool:
		if enc == null:
			continue
		if exclude_encounter != null and enc == exclude_encounter:
			continue
		candidates.append(enc)

	if candidates.is_empty():
		return encounter_pool[randi() % encounter_pool.size()]
	return candidates[randi() % candidates.size()]


func pick_random_room(exclude_scene: PackedScene = null) -> PackedScene:
	if room_scenes.is_empty():
		return null
	if room_scenes.size() == 1:
		return room_scenes[0]

	var candidates: Array[PackedScene] = []
	for scene in room_scenes:
		if scene == null:
			continue
		if avoid_repeating_last_room and exclude_scene != null and scene == exclude_scene:
			continue
		candidates.append(scene)

	if candidates.is_empty():
		return room_scenes[randi() % room_scenes.size()]
	return candidates[randi() % candidates.size()]


func pick_random_enemy() -> PackedScene:
	if enemy_pool.is_empty():
		return null
	return enemy_pool[randi() % enemy_pool.size()]
