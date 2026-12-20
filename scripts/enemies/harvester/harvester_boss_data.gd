class_name HarvesterBossData
extends Resource
## Master balancing Resource for Floor 1 Boss: B1 — The Harvester.
## Covers Intro, Phase 1 (Crane Sweep, Crusher Slam, 4x Homing Missiles),
## Phase 2 (50% HP Open Furnace, Vacuum Pull + Heated Floor, Furnace Slam Fire Ring),
## Poise-Break Overheat Stagger, and Botanical Liberation Death.

@export_group("Intro & Poise Overheat")
@export_range(0.5, 4.0, 0.05) var intro_duration: float = 2.00
## Breathing pause in Idle between consecutive boss attacks so skills don't chain non-stop.
@export_range(0.2, 3.0, 0.05) var post_attack_idle_delay: float = 1.25
@export_range(20.0, 500.0, 5.0) var poise_max: float = 120.0
@export_range(0.5, 3.0, 0.05) var overheat_stagger_duration: float = 1.20
@export_range(1.0, 2.5, 0.05) var overheat_damage_multiplier: float = 1.40
@export_range(1.0, 4.0, 0.1) var death_liberation_duration: float = 2.60

@export_group("Phase 1: Crane Sweep (Right Arm 140 deg)")
@export_range(2.0, 12.0, 0.25) var crane_sweep_range: float = 5.4
@export_range(0.2, 2.0, 0.05) var crane_sweep_windup: float = 0.85
@export_range(0.2, 1.5, 0.05) var crane_sweep_slash: float = 0.55
@export_range(0.0, 0.5, 0.01) var crane_sweep_hitbox_start: float = 0.08
@export_range(0.1, 0.55, 0.01) var crane_sweep_hitbox_end: float = 0.34
@export_range(5.0, 100.0, 1.0) var crane_sweep_damage: float = 24.0
@export_range(2.0, 25.0, 0.5) var crane_sweep_knockback: float = 11.0
@export_range(0.5, 8.0, 0.1) var crane_sweep_cooldown: float = 2.0

@export_group("Phase 1: Crusher Slam (Left Flank Anti-Hug)")
@export_range(1.5, 10.0, 0.25) var crusher_slam_range: float = 4.4
@export_range(0.3, 2.0, 0.05) var crusher_slam_duration: float = 0.95
@export_range(0.1, 0.9, 0.01) var crusher_slam_hitbox_start: float = 0.48
@export_range(0.2, 0.95, 0.01) var crusher_slam_hitbox_end: float = 0.66
@export_range(5.0, 100.0, 1.0) var crusher_slam_damage: float = 26.0
@export_range(2.0, 25.0, 0.5) var crusher_slam_knockback: float = 12.0
@export_range(0.5, 8.0, 0.1) var crusher_slam_cooldown: float = 2.4

@export_group("Phase 1: Missile Barrage (4x Homing)")
@export_range(3.0, 18.0, 0.25) var missile_trigger_min_range: float = 6.2
@export_range(0.4, 2.5, 0.05) var missile_barrage_duration: float = 1.10
@export_range(1, 8, 1) var missile_count: int = 4
@export_range(2.0, 20.0, 0.25) var missile_speed: float = 8.5
@export_range(0.5, 10.0, 0.1) var missile_turn_rate: float = 2.4
@export_range(1.0, 10.0, 0.25) var missile_lifetime: float = 4.0
@export_range(5.0, 80.0, 1.0) var missile_damage: float = 14.0
@export_range(1.0, 12.0, 0.25) var missile_cooldown: float = 4.2
@export var missile_scene: PackedScene

@export_group("Phase 2: Furnace Open, Vacuum Pull & Fire Ring")
@export_range(0.1, 0.9, 0.05) var phase2_hp_ratio: float = 0.50
@export_range(0.5, 3.0, 0.05) var phase2_transition_duration: float = 1.40
@export_range(0.0, 25.0, 0.5) var phase2_pushback_force: float = 12.0
@export_range(2.0, 12.0, 0.5) var phase2_pushback_radius: float = 6.5
@export_range(0.5, 5.0, 0.1) var vacuum_pull_duration: float = 2.40
@export_range(1.0, 16.0, 0.25) var vacuum_pull_strength: float = 6.2
@export_range(1.5, 6.0, 0.1) var vacuum_close_trigger_distance: float = 2.8
@export_range(2.0, 15.0, 0.25) var vacuum_cooldown: float = 5.5
@export_range(0.2, 1.5, 0.05) var furnace_slam_duration: float = 0.65
@export_range(0.05, 0.6, 0.01) var furnace_slam_hitbox_start: float = 0.16
@export_range(0.15, 0.65, 0.01) var furnace_slam_hitbox_end: float = 0.42
@export_range(5.0, 100.0, 1.0) var furnace_slam_damage: float = 28.0
@export_range(2.0, 25.0, 0.5) var furnace_slam_knockback: float = 13.0

@export_group("Phase 2: Heated Floor Grates")
@export_range(0.5, 6.0, 0.1) var heated_grate_cooldown: float = 2.8
@export_range(0.2, 2.0, 0.05) var heated_grate_warn_duration: float = 0.90
@export_range(0.3, 3.0, 0.05) var heated_grate_active_duration: float = 1.30
@export_range(5.0, 60.0, 1.0) var heated_grate_damage: float = 12.0
