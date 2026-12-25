class_name OrderedRoomPool
extends FloorRoomPool
## Gives its rooms and encounters one after the other instead of at random. After the last one it stays there.


func pick_random_room(current: PackedScene = null) -> PackedScene:
	return room_scenes[mini(room_scenes.find(current) + 1, room_scenes.size() - 1)]


func pick_random_encounter(current: RoomEncounterConfig = null) -> RoomEncounterConfig:
	return encounter_pool[mini(encounter_pool.find(current) + 1, encounter_pool.size() - 1)]
