class_name CarePodAttackData
extends EnemyAttackData
## Balancing Resource for The Care-Pod's Evasive Tripod Hop & 6-Seed Radial Thorn Nova.

@export_group("Radial Thorn-Seed Nova")
@export_range(3, 12, 1) var projectile_count: int = 6
@export_range(1.0, 20.0, 0.25) var projectile_speed: float = 5.2
@export_range(0.5, 10.0, 0.25) var projectile_lifetime: float = 3.5
@export_range(0.0, 0.5, 0.01) var nova_release_time: float = 0.12
@export_range(0.1, 1.5, 0.05) var nova_recovery_duration: float = 0.35
@export_range(0.5, 5.0, 0.1) var danger_ring_radius: float = 2.2
@export var projectile_scene: PackedScene

@export_group("Tripod Hop Repositioning")
@export_range(1.0, 12.0, 0.25) var evade_trigger_range: float = 4.2
@export_range(1.5, 15.0, 0.25) var reposition_interval: float = 5.5
@export_range(0.1, 1.0, 0.05) var hop_takeoff_duration: float = 0.25
@export_range(0.2, 1.5, 0.05) var hop_air_duration: float = 0.55
@export_range(0.5, 6.0, 0.25) var hop_arc_height: float = 2.6
@export_range(2.0, 14.0, 0.25) var hop_distance: float = 6.0
@export_range(0.1, 1.0, 0.05) var hop_land_duration: float = 0.25
