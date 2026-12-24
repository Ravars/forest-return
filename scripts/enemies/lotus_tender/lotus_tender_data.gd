class_name LotusTenderData
extends Resource
## Balancing for The Lotus-Tender.

@export_group("Sanctuary")
@export_range(1.0, 8.0, 0.1) var ring_radius: float = 3.8
## Ring size once the water column is broken.
@export_range(0.1, 1.0, 0.05) var broken_ring_scale: float = 0.5
@export_range(0.2, 3.0, 0.05) var open_windup: float = 0.7
@export_range(1.0, 15.0, 0.1) var channel_duration: float = 6.5
@export_range(0.2, 3.0, 0.05) var pulse_interval: float = 0.9
## Health each other enemy in the ring regains per pulse.
@export_range(0.0, 50.0, 0.5) var enemy_heal: float = 5.0
## Health the player regains per pulse while no other enemy stands in the ring.
@export_range(0.0, 50.0, 0.5) var player_heal: float = 3.0
## Most the player can get out of one Lotus-Tender.
@export_range(0.0, 100.0, 1.0) var player_heal_total: float = 15.0
@export_range(0.1, 15.0, 0.1) var sanctuary_cooldown: float = 3.6

@export_group("Position")
@export_range(0.5, 6.0, 0.1) var follow_distance: float = 2.2
@export_range(0.5, 12.0, 0.1) var player_distance: float = 4.5
@export_range(0.5, 10.0, 0.1) var max_walk_time: float = 3.0

@export_group("Pollen swipe")
@export_range(0.5, 6.0, 0.1) var swipe_trigger_range: float = 2.4
@export_range(0.5, 6.0, 0.1) var swipe_reach: float = 2.9
@export_range(20.0, 360.0, 5.0) var swipe_arc_degrees: float = 140.0
@export_range(0.1, 2.0, 0.05) var swipe_windup: float = 0.6
@export_range(0.0, 100.0, 0.5) var swipe_damage: float = 11.0
@export_range(0.1, 10.0, 0.1) var swipe_cooldown: float = 2.4

@export_group("Opening")
@export_range(0.1, 8.0, 0.1) var wilt_duration: float = 2.6
@export_range(1.0, 4.0, 0.05) var wilt_damage_multiplier: float = 1.5
