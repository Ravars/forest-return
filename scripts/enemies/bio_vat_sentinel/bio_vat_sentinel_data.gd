class_name BioVatSentinelData
extends Resource
## Balancing for The Bio-Vat Sentinel.

@export_group("Beam")
@export_range(0.3, 3.0, 0.05) var charge_duration: float = 1.15
## The fan stops following the player this long before the beam starts.
@export_range(0.1, 1.5, 0.05) var lock_time: float = 0.45
@export_range(0.1, 5.0, 0.05) var charge_turn_rate: float = 1.5
@export_range(0.3, 5.0, 0.05) var sweep_duration: float = 1.5
@export_range(10.0, 180.0, 1.0) var sweep_arc_degrees: float = 70.0
@export_range(2.0, 25.0, 0.1) var beam_range: float = 11.0
@export_range(0.05, 2.0, 0.01) var beam_half_width: float = 0.38
@export_range(0.0, 100.0, 0.5) var beam_damage: float = 15.0
## What the beam does to other enemies it crosses.
@export_range(0.0, 100.0, 0.5) var beam_enemy_damage: float = 10.0
## The same beam after a scarab turned by the player has split it.
@export_range(0.0, 100.0, 0.5) var turned_damage: float = 26.0
@export_range(0.1, 10.0, 0.1) var beam_cooldown: float = 2.2
## Two sentinels never start charging closer together than this.
@export_range(0.0, 5.0, 0.1) var shared_gap: float = 1.6

@export_group("Position")
@export_range(1.0, 20.0, 0.1) var fire_distance: float = 9.0
@export_range(0.1, 10.0, 0.1) var aim_turn_rate: float = 2.4

@export_group("Openings")
@export_range(0.1, 5.0, 0.1) var vent_duration: float = 1.4
@export_range(1.0, 4.0, 0.05) var vent_damage_multiplier: float = 1.35
@export_range(0.1, 10.0, 0.1) var stun_duration: float = 3.0
@export_range(1.0, 4.0, 0.05) var stun_damage_multiplier: float = 1.6
## Without cooling water every pause after a beam is this much longer.
@export_range(1.0, 5.0, 0.05) var broken_rest_scale: float = 1.5

@export_group("Flood")
@export_range(0.5, 8.0, 0.1) var flood_radius: float = 3.6
@export_range(0.0, 100.0, 0.5) var flood_damage: float = 16.0
@export_range(0.0, 20.0, 0.1) var flood_duration: float = 6.0
@export_range(0.1, 1.0, 0.05) var flood_slow: float = 0.55
