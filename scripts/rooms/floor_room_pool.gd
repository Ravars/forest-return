class_name FloorRoomPool
extends Resource
## Balancing Resource defining the random room pool and enemy encounter pool for a Floor.

@export_group("Floor Progression")
@export var floor_code: String = "FL-01"
@export var floor_name: String = "THE TRASHBIN"
## If true, entering a RoomRunManager with this pool starts a fresh run (resets RunPowers/RunStats).
@export var resets_run_state: bool = false
## Number of combat rooms the player must clear on this floor before an exit door leads to the Boss.
@export_range(1, 20, 1) var rooms_before_boss: int = 5
## Scene path for this floor's Boss Fight (empty = endless room loop on this floor).
@export var boss_scene_path: String = ""
## Shown once the last room is cleared.
@export var final_exit_prompt: String = "ENTER BOSS ARENA"
## Room name in the HUD instead of "FL-01 · RM 03". Empty = numbered.
@export var room_code: String = ""

@export_group("Rooms")
@export var room_scenes: Array[PackedScene] = []
@export var avoid_repeating_last_room: bool = true

@export_group("Rat Village Hideout")
## Safe sanctuary hideout rooms (e.g. Cozy Camp, Supply Alley) to buy, rest and trade in. They do not count toward the boss room count.
@export var hideout_room_scenes: Array[PackedScene] = []
## Chance per cleared room. If none was visited by the last room before the boss room, a door is certain there.
@export_range(0.0, 1.0, 0.05) var hideout_door_chance: float = 0.0
@export_range(0, 5, 1) var max_hideouts_per_floor: int = 1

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


func pick_random_hideout_room() -> PackedScene:
	if hideout_room_scenes.is_empty():
		return null
	return hideout_room_scenes[randi() % hideout_room_scenes.size()]


func pick_random_enemy() -> PackedScene:
	if enemy_pool.is_empty():
		return null
	return enemy_pool[randi() % enemy_pool.size()]
