class_name GlasswingCombatData
extends EnemyAttackData
## Balancing Resource for 12 — The Glasswing Skimmer's 3-bolt needle volley,
## sideways StrafeDash_Burst, and close-range DiveSting_Melee.

@export_group("Needle Volley & Laser Lock")
@export_range(3.0, 18.0, 0.25) var volley_max_range: float = 13.5
@export_range(0.2, 1.2, 0.05) var aim_lock_duration: float = 0.50
@export_range(0.1, 1.0, 0.05) var aim_tracking_lock_time: float = 0.32
@export_range(0.2, 1.2, 0.05) var volley_fire_duration: float = 0.55
@export_range(1, 5, 1) var volley_bolt_count: int = 3
@export_range(8.0, 30.0, 0.5) var needle_speed: float = 17.0
@export_range(4.0, 25.0, 1.0) var needle_damage: float = 9.0

@export_group("Strafe Dash Burst")
@export_range(0.15, 0.8, 0.01) var strafe_dash_duration: float = 0.35
@export_range(8.0, 24.0, 0.5) var strafe_dash_speed: float = 14.5

@export_group("Close-Range Dive Sting")
@export_range(1.0, 4.5, 0.1) var dive_trigger_range: float = 2.6
@export_range(0.25, 1.0, 0.05) var dive_duration: float = 0.55
@export_range(0.1, 0.45, 0.01) var dive_hitbox_start: float = 0.16
@export_range(0.2, 0.5, 0.01) var dive_hitbox_end: float = 0.38
@export_range(5.0, 35.0, 1.0) var dive_damage: float = 15.0
@export_range(0.5, 5.0, 0.1) var dive_cooldown: float = 2.0
