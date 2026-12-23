class_name ThornRiflemanRailData
extends Resource
## Balancing for the Thorn-Rifleman's railshot and its slow repositioning walk.

@export_group("Positioning")
@export_range(2.0, 20.0, 0.1) var preferred_range: float = 9.0
@export_range(0.0, 20.0, 0.1) var min_range: float = 5.0
@export_range(4.0, 30.0, 0.1) var max_range: float = 16.0
@export_range(0.5, 6.0, 0.1) var max_reposition_time: float = 2.4
## Points closer to the player than this are never walked through.
@export_range(0.0, 6.0, 0.1) var player_clearance: float = 3.0

@export_group("Telegraph")
## Legs bracing before the laser switches on.
@export_range(0.0, 2.0, 0.01) var deploy_duration: float = 0.36
@export_range(0.1, 3.0, 0.01) var track_duration: float = 0.90
## Direction is frozen for this long before the shot: the dodge window.
@export_range(0.05, 1.0, 0.01) var lock_duration: float = 0.30
@export_range(0.1, 12.0, 0.05) var track_turn_rate_start: float = 3.6
@export_range(0.0, 12.0, 0.05) var track_turn_rate_end: float = 0.45

@export_group("Railshot")
@export_range(0.0, 200.0, 0.5) var damage: float = 24.0
@export_range(0.0, 200.0, 0.5) var friendly_fire_damage: float = 28.0
@export_range(0.0, 200.0, 0.5) var friendly_fire_poise: float = 60.0
@export_range(0.05, 2.0, 0.01) var shot_half_width: float = 0.42
@export_range(5.0, 60.0, 0.5) var shot_length: float = 26.0
@export_range(0.0, 30.0, 0.5) var knockback: float = 9.0
@export_range(0.1, 5.0, 0.05) var recoil_duration: float = 1.15
@export_range(0.1, 10.0, 0.1) var cooldown: float = 1.7

@export_group("Punish")
## Extra damage taken while the rail vents after a shot, or after being knocked out of aim.
@export_range(1.0, 4.0, 0.05) var vent_damage_multiplier: float = 1.35
## Poise damage absorbed while aiming before the shot is broken.
@export_range(1.0, 200.0, 1.0) var aim_break_poise: float = 16.0
@export_range(0.1, 4.0, 0.05) var aim_break_duration: float = 1.10
