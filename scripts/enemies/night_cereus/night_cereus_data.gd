class_name NightCereusData
extends Resource
## Balancing for 22 The Night-Cereus.

@export_group("Shade")
## Damage it takes while shut.
@export_range(0.0, 1.0, 0.05) var closed_damage_multiplier: float = 0.25
## Gives up on a shady spot it cannot reach.
@export_range(1.0, 20.0, 0.5) var seek_timeout: float = 6.0

@export_group("Petals")
@export_range(1.0, 25.0, 0.5) var fire_range: float = 12.0
@export_range(0.1, 3.0, 0.05) var open_duration: float = 0.5
@export_range(0.1, 3.0, 0.05) var aim_duration: float = 0.75
## Open and doing nothing between two fans.
@export_range(0.1, 6.0, 0.05) var rest_duration: float = 1.5
@export_range(1, 15) var petal_count: int = 5
@export_range(0.0, 180.0, 1.0) var fan_degrees: float = 60.0
@export_range(0.0, 60.0, 1.0) var petal_damage: float = 10.0
@export_range(1.0, 30.0, 0.5) var petal_speed: float = 9.0
@export_range(0.1, 5.0, 0.05) var petal_lifetime: float = 1.3

@export_group("Wilting")
@export_range(0.1, 10.0, 0.05) var wilt_duration: float = 2.5
@export_range(1.0, 4.0, 0.05) var wilt_damage_multiplier: float = 1.6
