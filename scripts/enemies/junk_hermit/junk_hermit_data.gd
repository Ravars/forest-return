class_name JunkHermitData
extends Resource
## Balancing for N15 The Junk-Hermit.

@export_group("Playing Dead")
## Sits still this long, then creeps for `creep_time`, then sits again.
@export_range(0.2, 5.0, 0.05) var hide_time: float = 1.2
@export_range(0.2, 6.0, 0.05) var creep_time: float = 1.5
@export_range(0.1, 1.5, 0.05) var peek_duration: float = 0.35

@export_group("Slam")
@export_range(0.5, 6.0, 0.05) var trigger_range: float = 1.9
@export_range(0.5, 6.0, 0.05) var slam_radius: float = 2.2
@export_range(0.0, 60.0, 1.0) var slam_damage: float = 16.0
@export_range(0.2, 3.0, 0.05) var windup_duration: float = 0.8
@export_range(0.0, 10.0, 0.1) var slam_cooldown: float = 1.5
## Shortest gap between the slams of two hermits.
@export_range(0.0, 5.0, 0.1) var slam_stagger: float = 0.7
## The shell gapes after a slam: hits reach the crab.
@export_range(0.2, 4.0, 0.05) var recover_duration: float = 1.1
@export_range(1.0, 3.0, 0.05) var recover_damage_multiplier: float = 1.3

@export_group("Shell")
## Damage a closed shell takes before it comes off. A heavy hit does it at once.
@export_range(1.0, 200.0, 1.0) var crate_health: float = 30.0
@export_range(1.0, 200.0, 1.0) var barrel_health: float = 20.0
@export_range(1.0, 200.0, 1.0) var lid_health: float = 44.0

@export_group("Flying Shell")
@export_range(1.0, 15.0, 0.1) var fly_distance: float = 6.5
@export_range(1.0, 30.0, 0.5) var fly_speed: float = 13.0
@export_range(0.2, 3.0, 0.05) var fly_radius: float = 1.0
@export_range(0.0, 100.0, 1.0) var crate_damage: float = 24.0
## The lid goes on through everybody in its way.
@export_range(0.0, 100.0, 1.0) var lid_damage: float = 16.0

@export_group("Without a Shell")
@export_range(1.0, 4.0, 0.05) var naked_speed_factor: float = 1.75
@export_range(1.0, 30.0, 0.5) var prop_seek_range: float = 13.0
## Gives up on a prop after this long and digs up a dumpster lid instead.
@export_range(0.5, 15.0, 0.5) var seek_timeout: float = 5.0
@export_range(0.0, 5.0, 0.1) var flee_time: float = 1.1
@export_range(0.2, 5.0, 0.05) var dig_duration: float = 0.9
## Half-way into a new shell.
@export_range(0.2, 5.0, 0.05) var wear_duration: float = 1.5
@export_range(1.0, 3.0, 0.05) var wear_damage_multiplier: float = 1.4
