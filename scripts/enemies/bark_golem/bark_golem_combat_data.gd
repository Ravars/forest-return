class_name BarkGolemCombatData
extends EnemyAttackData
## Balancing Resource for 08 — The Bark-Golem's Overhead Slam (7 wood splinters),
## Anti-Flank Shield Bash, Frontal Block, and Strong-Form Guard-Break Punish Window.

@export_group("Overhead Slam & Splinter Fan")
@export_range(1.5, 10.0, 0.1) var slam_trigger_range: float = 5.4
@export_range(0.2, 2.0, 0.05) var slam_windup_duration: float = 0.90
@export_range(0.1, 1.5, 0.05) var slam_tracking_lock_time: float = 0.60
@export_range(0.15, 1.2, 0.05) var slam_impact_duration: float = 0.45
@export_range(0.0, 0.4, 0.01) var slam_hitbox_start: float = 0.06
@export_range(0.05, 0.45, 0.01) var slam_hitbox_end: float = 0.24
@export_range(0.2, 1.5, 0.05) var slam_recovery_duration: float = 0.65
@export_range(3, 11, 1) var splinter_count: int = 7
@export_range(20.0, 140.0, 2.0) var splinter_fan_angle_deg: float = 84.0
@export_range(4.0, 24.0, 0.5) var splinter_speed: float = 12.5
@export_range(0.3, 3.0, 0.1) var splinter_lifetime: float = 1.35
@export_range(2.0, 40.0, 1.0) var splinter_damage: float = 10.0

@export_group("Anti-Flank Shield Bash")
@export_range(1.0, 5.0, 0.1) var bash_trigger_range: float = 2.7
@export_range(0.2, 1.2, 0.05) var bash_duration: float = 0.60
@export_range(0.05, 0.5, 0.01) var bash_hitbox_start: float = 0.18
@export_range(0.1, 0.6, 0.01) var bash_hitbox_end: float = 0.38
@export_range(5.0, 50.0, 1.0) var bash_damage: float = 15.0
@export_range(2.0, 20.0, 0.5) var bash_knockback: float = 10.0
@export_range(0.5, 6.0, 0.1) var bash_cooldown: float = 2.2

@export_group("Frontal Shield & Guard-Break Punish")
@export_range(0.1, 0.6, 0.01) var block_hit_duration: float = 0.25
@export_range(0.3, 1.5, 0.05) var shield_break_stagger_duration: float = 0.85
@export_range(0.5, 4.0, 0.1) var exposed_punish_duration: float = 1.50
@export_range(1.0, 2.5, 0.05) var exposed_damage_multiplier: float = 1.45
