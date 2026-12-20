class_name RoomEncounterConfig
extends Resource
## Defines a full multi-wave combat encounter for a room (typically 2-3 waves).
## Triggers once the player starts moving in the room.

@export var encounter_name: String = "Floor 1 Encounter"
@export var waves: Array[EnemyWaveConfig] = []
## Distance player must move from EntryPoint (or attack/dash) to trigger Wave 1.
@export_range(0.1, 4.0, 0.05) var player_move_trigger_distance: float = 0.75
