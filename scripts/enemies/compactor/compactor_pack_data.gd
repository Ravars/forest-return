class_name CompactorPackData
extends Resource
## Balancing for everything The Compactor does besides the leap bite itself.

@export_group("Pack Turns")
## How many of the pack may attack at the same moment; the others circle.
@export_range(1, 6, 1) var max_attackers: int = 2
## Shortest gap between two attacks of the pack starting.
@export_range(0.0, 2.0, 0.05) var attack_stagger: float = 0.3
@export_range(2.0, 10.0, 0.1) var circle_radius: float = 4.4

@export_group("Missed Bite")
## Jaws stay planted in the floor this long when the bite hits nothing.
@export_range(0.1, 3.0, 0.05) var stuck_duration: float = 0.95
@export_range(1.0, 3.0, 0.05) var stuck_damage_multiplier: float = 1.3

@export_group("Bowling")
## A heavy hit turns it into a projectile while it slides faster than this.
@export_range(0.5, 15.0, 0.5) var bowl_min_speed: float = 3.5
@export_range(0.3, 2.0, 0.05) var bowl_radius: float = 0.95
@export_range(0.0, 60.0, 1.0) var bowl_damage: float = 10.0
@export_range(0.0, 60.0, 1.0) var wall_damage: float = 10.0
@export_range(0.0, 3.0, 0.05) var wall_stun: float = 0.8

@export_group("Scrap Feast")
@export_range(1.0, 15.0, 0.5) var scrap_seek_range: float = 7.0
@export_range(0.2, 4.0, 0.05) var feast_duration: float = 1.35
@export_range(1.0, 2.0, 0.05) var crammed_scale: float = 1.3
@export_range(1.0, 5.0, 0.1) var crammed_health_factor: float = 1.6

@export_group("Scrap Spit")
@export_range(1.0, 15.0, 0.1) var spit_range: float = 8.5
@export_range(1.0, 10.0, 0.1) var spit_keep_distance: float = 5.0
@export_range(0.1, 2.0, 0.05) var spit_windup: float = 0.55
@export_range(0.1, 2.0, 0.05) var spit_flight: float = 0.75
@export_range(0.1, 2.0, 0.05) var spit_recovery: float = 0.7
@export_range(0.0, 60.0, 1.0) var spit_damage: float = 11.0
@export_range(0.3, 3.0, 0.05) var spit_radius: float = 1.1
@export_range(0.5, 5.0, 0.1) var spit_spacing: float = 2.1

@export_group("Crammed Burst")
## Killed while crammed, it goes off among its friends. Never hurts the player.
@export_range(0.0, 100.0, 1.0) var burst_damage: float = 24.0
@export_range(0.5, 6.0, 0.1) var burst_radius: float = 2.6
