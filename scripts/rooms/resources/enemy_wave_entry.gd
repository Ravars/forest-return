class_name EnemyWaveEntry
extends Resource
## Defines one enemy type & count range inside a Wave, plus its ceiling-drop timing.
## Allows tuning swarm fodder (e.g. 3-4 Compactors) separately from heavies (e.g. 1 Weed-Wacker).

@export var enemy_scene: PackedScene
@export_range(1, 8, 1) var min_count: int = 1
@export_range(1, 10, 1) var max_count: int = 1

@export_group("Ceiling Drop Timing")
@export_range(0.05, 2.0, 0.05) var stagger_delay: float = 0.25
@export_range(0.2, 2.0, 0.05) var telegraph_duration: float = 0.55
@export_range(4.0, 20.0, 0.5) var drop_height: float = 11.0
@export_range(0.12, 1.0, 0.02) var drop_duration: float = 0.26


func roll_count() -> int:
	var lo := mini(min_count, max_count)
	var hi := maxi(min_count, max_count)
	return randi_range(maxi(lo, 1), maxi(hi, 1))
