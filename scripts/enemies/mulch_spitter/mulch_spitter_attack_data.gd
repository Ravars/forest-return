class_name MulchSpitterAttackData
extends EnemyAttackData
## Balancing Resource for The Mulch-Spitter's catapult sludge lob, kiting ranges,
## acid-moss puddles, and 50% HP glass-break degradation.

@export_group("Zoning & Mobility")
@export_range(1.0, 20.0, 0.25) var retreat_trigger_range: float = 4.8
@export_range(2.0, 25.0, 0.25) var optimal_min_range: float = 6.5
@export_range(4.0, 30.0, 0.25) var optimal_max_range: float = 11.5
@export_range(0.1, 2.0, 0.05) var retreat_speed_multiplier: float = 0.90
@export_range(0.1, 1.5, 0.05) var grounded_speed_multiplier: float = 0.48

@export_group("50% HP Glass-Break")
@export_range(0.1, 0.9, 0.05) var dome_break_hp_ratio: float = 0.50
@export_range(0.1, 2.0, 0.05) var dome_break_stagger_duration: float = 0.55

@export_group("Lob & Projectile")
## Seconds into Attack_Lob when the projectile spawns at peak arm extension.
@export_range(0.0, 1.0, 0.01) var lob_release_time: float = 0.15
@export_range(0.1, 2.0, 0.05) var reload_duration: float = 0.45
@export_range(0.15, 3.0, 0.05) var projectile_flight_time: float = 0.60
@export_range(0.5, 10.0, 0.25) var projectile_arc_height: float = 3.2
@export_range(0.0, 1.5, 0.05) var prediction_lead_seconds: float = 0.35
@export var projectile_scene: PackedScene

@export_group("Acid-Moss Puddle")
@export_range(0.5, 6.0, 0.1) var puddle_radius: float = 2.1
@export_range(0.5, 20.0, 0.5) var puddle_duration: float = 6.0
@export_range(0.1, 1.0, 0.05) var puddle_slow_multiplier: float = 0.55
@export var puddle_scene: PackedScene
