class_name WeedWackerChargeData
extends EnemyAttackData
## Balancing Resource for The Weed-Wacker's Saw-Charge & Wall-Crash loop.

@export_group("Charge Execution")
@export_range(2.0, 30.0, 0.25) var charge_speed: float = 12.5
@export_range(2.0, 30.0, 0.5) var max_charge_distance: float = 11.0
@export_range(0.1, 2.0, 0.05) var brake_duration: float = 0.45
@export_range(1.0, 50.0, 0.5) var brake_friction: float = 22.0

@export_group("Wall-Crash Punish")
@export_range(0.1, 1.0, 0.05) var wall_crash_impact_duration: float = 0.30
@export_range(0.0, 15.0, 0.25) var wall_crash_recoil_speed: float = 4.5
@export_range(0.5, 6.0, 0.1) var wall_crash_stun_duration: float = 2.50
@export_range(0.1, 1.5, 0.05) var wall_crash_recover_duration: float = 0.40
## Bonus damage multiplier while stunned with cracked coolant jug.
@export_range(1.0, 3.0, 0.05) var stunned_damage_multiplier: float = 1.35
## Minimum alignment against a wall normal to count as a head-on wall crash.
@export_range(0.1, 1.0, 0.05) var wall_normal_dot_threshold: float = 0.45
