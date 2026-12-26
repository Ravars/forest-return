class_name SaguaroBruiserData
extends Resource
## Balancing for 21 The Saguaro-Bruiser. Every shape is what is drawn on the sand before the blow.

@export_group("Choosing")
@export_range(0.5, 8.0, 0.1) var trigger_range: float = 2.9
@export_range(0.0, 10.0, 0.1) var attack_cooldown: float = 1.0

@export_group("Left Hook")
@export_range(0.0, 80.0, 1.0) var hook_damage: float = 18.0
@export_range(0.1, 3.0, 0.05) var hook_windup: float = 0.65
@export_range(0.5, 6.0, 0.05) var hook_reach: float = 2.7
## Either side of straight ahead.
@export_range(10.0, 180.0, 1.0) var hook_half_angle: float = 80.0

@export_group("Right Slam")
@export_range(0.0, 80.0, 1.0) var slam_damage: float = 22.0
@export_range(0.1, 3.0, 0.05) var slam_windup: float = 0.85
@export_range(0.5, 6.0, 0.05) var slam_radius: float = 1.7
@export_range(0.0, 6.0, 0.05) var slam_ahead: float = 1.7

@export_group("Both Arms")
@export_range(0.0, 80.0, 1.0) var clap_damage: float = 26.0
@export_range(0.1, 3.0, 0.05) var clap_windup: float = 1.0
@export_range(0.5, 6.0, 0.05) var clap_radius: float = 2.6
@export_range(0.0, 6.0, 0.05) var clap_ahead: float = 1.5

@export_group("Openings")
@export_range(0.1, 5.0, 0.05) var recover_duration: float = 1.1
@export_range(1.0, 3.0, 0.05) var recover_damage_multiplier: float = 1.2
## Damage an arm takes before it breaks off. The body takes that damage too.
@export_range(1.0, 300.0, 1.0) var arm_health: float = 40.0
@export_range(0.1, 5.0, 0.05) var arm_break_duration: float = 1.2
@export_range(1.0, 3.0, 0.05) var armless_damage_multiplier: float = 1.4
