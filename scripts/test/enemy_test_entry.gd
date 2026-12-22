class_name EnemyTestEntry
extends Resource
## Metadata entry describing a single testable enemy or boss in the Enemy Test Arena.

@export var display_name: String = "Enemy"
@export var category: String = "Floor 1"
@export var enemy_scene: PackedScene
@export var spawn_distance: float = 8.0
@export var is_boss: bool = false
