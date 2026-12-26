class_name EnemyStats
extends Resource
## Base balancing Resource shared by all enemies in Forest Return.
## Create a `.tres` instance per enemy archetype to tune combat in the Inspector.

@export_group("Identity")
@export var enemy_id: StringName = &"enemy_base"
@export var display_name: String = "Enemy"
## Explicit audio archetype key for EnemyAudioController (optional; falls back to scene/node name).
@export var audio_archetype_id: StringName = &""

@export_group("Capabilities")
@export var is_boss: bool = false
@export var immune_to_root_bind: bool = false

@export_group("Vitals")
@export_range(1.0, 5000.0, 1.0) var max_health: float = 40.0

@export_group("Movement")
@export_range(0.0, 30.0, 0.1) var move_speed: float = 4.2
@export_range(1.0, 100.0, 0.5) var acceleration: float = 18.0
@export_range(1.0, 100.0, 0.5) var friction: float = 16.0
@export_range(1.0, 30.0, 0.5) var turn_speed: float = 10.0
@export_range(0.0, 50.0, 0.5) var gravity: float = 24.0

@export_group("Detection & Pack")
@export_range(1.0, 50.0, 0.5) var detection_range: float = 12.0
@export_range(1.0, 60.0, 0.5) var leash_range: float = 18.0
@export_range(0.0, 20.0, 0.5) var pack_aggro_radius: float = 6.0
@export_range(0.0, 5.0, 0.1) var separation_radius: float = 1.15
@export_range(0.0, 20.0, 0.5) var separation_weight: float = 3.2

@export_group("Poise & Hit Feedback")
@export_range(0.0, 500.0, 1.0) var poise_threshold: float = 20.0
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.0
@export_range(0.0, 20.0, 0.5) var light_hit_knockback_scale: float = 0.55
@export_range(0.0, 20.0, 0.5) var heavy_stagger_knockback_scale: float = 1.25
@export_range(0.05, 1.5, 0.01) var hit_react_duration: float = 0.20
@export_range(0.1, 2.0, 0.01) var stagger_duration: float = 0.45
@export_range(0.1, 3.0, 0.01) var death_duration: float = 0.65
## Breathing pause between completing an attack/reaction state and starting the next skill.
@export_range(0.0, 3.0, 0.05) var state_transition_delay: float = 0.65
