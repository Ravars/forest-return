class_name PrunerDashSlashData
extends EnemyAttackData
## Balancing Resource for The Pruner's Double-Snap Dash-Slash & X-Cross sequence.

@export_group("Dash-Slash Spacing")
@export_range(1.0, 12.0, 0.1) var min_trigger_range: float = 3.0
@export_range(2.0, 18.0, 0.1) var max_trigger_range: float = 8.2

@export_group("Double-Snap Telegraph (0.55s)")
## First white glint cross timing inside telegraph.
@export_range(0.05, 1.0, 0.01) var first_snap_time: float = 0.16
## Second white glint cross timing inside telegraph.
@export_range(0.10, 1.0, 0.01) var second_snap_time: float = 0.34

@export_group("Active Dash")
@export_range(6.0, 32.0, 0.25) var dash_speed: float = 19.0
@export_range(2.0, 16.0, 0.25) var max_dash_distance: float = 7.2
## Distance from player at which the Pruner transitions from DashLoop into XCross.
@export_range(0.5, 4.0, 0.1) var slash_proximity_distance: float = 1.65

@export_group("X-Cross Slash & Blade-Lock Recovery")
@export_range(0.1, 1.0, 0.01) var xcross_duration: float = 0.30
@export_range(0.0, 0.5, 0.01) var xcross_hitbox_start: float = 0.04
@export_range(0.05, 0.6, 0.01) var xcross_hitbox_end: float = 0.22
@export_range(0.0, 12.0, 0.25) var xcross_forward_slide_speed: float = 5.5
@export_range(0.15, 2.0, 0.05) var blade_lock_duration: float = 0.60

@export_group("Backstep Reposition")
@export_range(0.15, 1.0, 0.01) var backstep_duration: float = 0.32
@export_range(4.0, 20.0, 0.25) var backstep_speed: float = 10.5
@export_range(0.5, 8.0, 0.1) var backstep_cooldown: float = 2.4
