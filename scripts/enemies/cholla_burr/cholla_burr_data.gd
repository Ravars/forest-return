class_name ChollaBurrData
extends Resource
## Balancing for 19 The Cholla-Burr.

@export_group("Throw")
@export_range(1.0, 15.0, 0.1) var throw_range: float = 7.5
## It backs off when the player is closer than the first, and comes up when further than the second.
@export_range(0.5, 10.0, 0.1) var near_distance: float = 3.2
@export_range(0.5, 12.0, 0.1) var far_distance: float = 5.8
@export_range(0.1, 2.0, 0.05) var windup_duration: float = 0.55
@export_range(1.0, 30.0, 0.5) var burr_speed: float = 8.5
@export_range(0.1, 5.0, 0.05) var burr_lifetime: float = 1.1
@export_range(0.0, 10.0, 0.1) var throw_cooldown: float = 1.7
## Shortest gap between the throws of two of them.
@export_range(0.0, 5.0, 0.1) var throw_stagger: float = 0.5

@export_group("Sticking")
## Damage a second while any burr sticks. More burrs do not hurt more, they are more to throw back.
@export_range(0.0, 20.0, 0.5) var cling_damage: float = 3.0
@export_range(0.5, 10.0, 0.5) var cling_time: float = 4.0
## What each burr does to the enemy it is shaken onto, or knocked back at.
@export_range(0.0, 60.0, 1.0) var shake_damage: float = 12.0
@export_range(1.0, 15.0, 0.5) var shake_range: float = 6.0

@export_group("Regrowing")
@export_range(1, 3) var burr_count: int = 3
@export_range(0.2, 6.0, 0.05) var regrow_duration: float = 1.8
@export_range(1.0, 3.0, 0.05) var regrow_damage_multiplier: float = 1.4
