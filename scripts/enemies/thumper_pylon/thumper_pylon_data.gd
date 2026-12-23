class_name ThumperPylonData
extends Resource
## Balancing for N8 The Thumper-Pylon. One beat = hoist + impact + retract, and it never changes.

@export_group("Beat")
@export_range(0.2, 3.0, 0.01) var hoist_duration: float = 0.85
@export_range(0.1, 1.0, 0.01) var impact_duration: float = 0.3
@export_range(0.2, 4.0, 0.05) var retract_duration: float = 1.1
## Shortest gap between the hoists of two pylons.
@export_range(0.0, 3.0, 0.05) var beat_stagger: float = 1.0
@export_range(1.0, 15.0, 0.1) var plant_range: float = 5.0
## Keeps pounding from the same spot until the player is further away than this.
@export_range(1.0, 20.0, 0.1) var stay_range: float = 7.5

@export_group("Weight")
@export_range(0.5, 5.0, 0.05) var slam_radius: float = 2.1
@export_range(0.0, 60.0, 1.0) var slam_damage: float = 20.0

@export_group("Rings")
@export_range(1, 4, 1) var ring_count: int = 2
@export_range(0.1, 2.0, 0.05) var ring_interval: float = 0.45
@export_range(1.0, 20.0, 0.1) var ring_speed: float = 6.5
@export_range(2.0, 15.0, 0.1) var ring_reach: float = 7.5
@export_range(0.1, 1.5, 0.02) var ring_half_width: float = 0.34
@export_range(0.0, 60.0, 1.0) var ring_damage: float = 12.0

@export_group("Rings on Enemies")
@export_range(0.0, 60.0, 1.0) var toss_damage: float = 4.0
@export_range(0.0, 15.0, 0.1) var toss_lift: float = 7.0
@export_range(0.0, 15.0, 0.1) var toss_push: float = 3.0

@export_group("Jam")
## Damage taken during one hoist that jams the weight. A heavy hit does it at once.
@export_range(1.0, 200.0, 1.0) var jam_damage: float = 26.0
@export_range(0.5, 8.0, 0.1) var jam_duration: float = 2.4
@export_range(1.0, 4.0, 0.05) var jam_damage_multiplier: float = 1.5
@export_range(0.0, 100.0, 1.0) var gold_ring_damage: float = 20.0
