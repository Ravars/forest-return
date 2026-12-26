class_name TumbleDroneData
extends Resource
## Balancing for 20 The Tumble-Drone.

@export_group("Roll")
@export_range(1.0, 20.0, 0.1) var trigger_range: float = 8.0
@export_range(0.1, 3.0, 0.05) var windup_duration: float = 0.75
@export_range(1.0, 30.0, 0.5) var roll_speed: float = 7.0
@export_range(1.0, 25.0, 0.5) var roll_distance: float = 9.5
@export_range(0.0, 60.0, 1.0) var roll_damage: float = 14.0
@export_range(0.2, 3.0, 0.05) var roll_radius: float = 0.95
@export_range(0.0, 10.0, 0.1) var roll_cooldown: float = 1.8
## Shortest gap between the rolls of two of them.
@export_range(0.0, 5.0, 0.1) var roll_stagger: float = 0.8
@export_range(0.1, 3.0, 0.05) var stop_duration: float = 0.7

@export_group("Hit Back")
@export_range(1.0, 40.0, 0.5) var hit_back_speed: float = 13.0
@export_range(1.0, 30.0, 0.5) var hit_back_distance: float = 13.0
## To each enemy in its way.
@export_range(0.0, 100.0, 1.0) var hit_back_damage: float = 22.0
@export_range(0.2, 3.0, 0.05) var hit_back_radius: float = 1.15
## Turns the ball towards an enemy this close to the way it was hit.
@export_range(0.0, 60.0, 1.0) var aim_help_degrees: float = 28.0

@export_group("Dizzy")
@export_range(0.2, 5.0, 0.05) var dizzy_duration: float = 1.8
@export_range(1.0, 3.0, 0.05) var dizzy_damage_multiplier: float = 1.4
