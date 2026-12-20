class_name BroodHopperSpawnData
extends EnemyAttackData
## Balancing Resource for 11 — The Brood-Hopper's Leap-and-Shake, Stationary Brood Spawn,
## TadpoleMineDrone minions, and defensive TongueSnap_Melee.

@export_group("Leap & Shake-Off")
@export_range(2.5, 14.0, 0.2) var leap_trigger_range: float = 9.5
@export_range(0.2, 1.2, 0.05) var leap_windup_duration: float = 0.50
@export_range(0.25, 1.2, 0.05) var leap_air_duration: float = 0.48
@export_range(4.0, 18.0, 0.25) var leap_horizontal_speed: float = 9.5
@export_range(4.0, 16.0, 0.25) var leap_vertical_impulse: float = 8.2
@export_range(0.25, 1.2, 0.05) var leap_land_shake_duration: float = 0.65

@export_group("Brood Spawning")
@export_range(1, 5, 1) var drones_per_spawn: int = 3
@export_range(2, 10, 1) var max_active_drones: int = 6
@export_range(0.3, 1.5, 0.05) var brood_burst_duration: float = 0.70
@export_range(2.0, 10.0, 0.2) var drone_speed: float = 4.6
@export_range(4.0, 30.0, 1.0) var drone_damage: float = 12.0

@export_group("TongueSnap Defensive Melee")
@export_range(1.0, 4.0, 0.1) var tongue_trigger_range: float = 2.35
@export_range(0.2, 1.0, 0.05) var tongue_duration: float = 0.40
@export_range(0.05, 0.35, 0.01) var tongue_hitbox_start: float = 0.12
@export_range(0.1, 0.4, 0.01) var tongue_hitbox_end: float = 0.28
@export_range(4.0, 30.0, 1.0) var tongue_damage: float = 13.0
@export_range(0.5, 5.0, 0.1) var tongue_cooldown: float = 1.6
