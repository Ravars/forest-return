class_name WeedWackerChargeData
extends EnemyAttackData
## Balancing Resource for The Weed-Wacker's Saw-Charge & Wall-Crash loop.

@export_group("Charge Execution")
@export_range(2.0, 30.0, 0.25) var charge_speed: float = 12.5
@export_range(2.0, 30.0, 0.5) var max_charge_distance: float = 11.0
@export_range(0.1, 2.0, 0.05) var brake_duration: float = 0.45
@export_range(1.0, 50.0, 0.5) var brake_friction: float = 22.0

@export_group("Turns")
## Shortest gap between two Weed-Wackers starting a charge.
@export_range(0.0, 4.0, 0.05) var charge_stagger: float = 1.1

@export_group("Mowing")
## The charge also throws other enemies out of its way.
@export_range(0.5, 2.5, 0.05) var mow_radius: float = 1.25
@export_range(0.0, 60.0, 1.0) var mow_damage: float = 10.0
@export_range(0.0, 20.0, 0.5) var mow_knockback: float = 11.0
## A shredded Compactor scrap pile sprays shrapnel on enemies near it.
@export_range(0.0, 60.0, 1.0) var shrapnel_damage: float = 8.0
@export_range(0.5, 5.0, 0.1) var shrapnel_radius: float = 2.2
## Enemies with this much health only take the dent.
@export_range(50.0, 1000.0, 10.0) var heavy_health: float = 160.0

@export_group("Steered By The Player")
## Degrees one hit bends the running charge towards where the hit pushes.
@export_range(0.0, 90.0, 1.0) var steer_light: float = 9.0
@export_range(0.0, 90.0, 1.0) var steer_mid: float = 16.0
@export_range(0.0, 90.0, 1.0) var steer_heavy: float = 38.0
## Bent this far in total, the charge belongs to the player: it hurts enemies only.
@export_range(5.0, 90.0, 1.0) var takeover_degrees: float = 18.0
@export_range(0.0, 100.0, 1.0) var steered_mow_damage: float = 26.0
@export_range(0.0, 10.0, 0.5) var steered_extra_distance: float = 5.0
@export_range(0.0, 60.0, 1.0) var steered_crash_damage: float = 15.0

@export_group("Saw Wedged")
## Crashing into a trash cube or dumpster wedges the blade; then it rips free with a spin.
@export_range(0.2, 4.0, 0.05) var wedged_duration: float = 1.6

@export_group("Saw Spin")
@export_range(0.5, 6.0, 0.1) var spin_trigger_range: float = 2.4
@export_range(0.2, 2.0, 0.05) var spin_windup: float = 0.65
@export_range(0.1, 1.0, 0.02) var spin_duration: float = 0.34
@export_range(0.5, 6.0, 0.1) var spin_radius: float = 2.7
@export_range(0.0, 60.0, 1.0) var spin_damage: float = 14.0
@export_range(0.1, 10.0, 0.1) var spin_cooldown: float = 2.4
## Stun after a heavy hit breaks the windup.
@export_range(0.2, 4.0, 0.05) var spin_broken_stun: float = 1.3

@export_group("Wall-Crash Punish")
@export_range(0.1, 1.0, 0.05) var wall_crash_impact_duration: float = 0.30
@export_range(0.0, 15.0, 0.25) var wall_crash_recoil_speed: float = 4.5
@export_range(0.5, 6.0, 0.1) var wall_crash_stun_duration: float = 2.50
@export_range(0.1, 1.5, 0.05) var wall_crash_recover_duration: float = 0.40
## Bonus damage multiplier while stunned with cracked coolant jug.
@export_range(1.0, 3.0, 0.05) var stunned_damage_multiplier: float = 1.35
## Minimum alignment against a wall normal to count as a head-on wall crash.
@export_range(0.1, 1.0, 0.05) var wall_normal_dot_threshold: float = 0.45
