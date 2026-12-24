class_name MirrorLilyData
extends Resource
## Balancing for The Mirror-Lily.

@export_group("Glass")
@export_range(0.3, 2.0, 0.01) var mirror_half_width: float = 0.95
## Reflections before the glass gives way.
@export_range(1, 6, 1) var bounces_to_crack: int = 3
## Bounces closer together than this count once (a whole needle volley is one).
@export_range(0.0, 2.0, 0.05) var bounce_merge_time: float = 0.5
## How often a Thorn-Rifleman that could shoot straight uses the mirror instead.
@export_range(0.0, 1.0, 0.05) var bank_chance: float = 0.75

@export_group("Position")
@export_range(2.0, 12.0, 0.1) var keep_distance: float = 5.0
@export_range(4.0, 20.0, 0.1) var max_distance: float = 9.0
@export_range(0.5, 6.0, 0.1) var max_drift_time: float = 4.5
@export_range(0.1, 10.0, 0.1) var turn_rate: float = 3.0
## Turning speed once the sniper's laser has almost settled.
@export_range(0.0, 5.0, 0.01) var turn_rate_locked: float = 0.22

@export_group("Turned by the player")
@export_range(0.5, 8.0, 0.1) var turned_duration: float = 2.8
@export_range(0.5, 10.0, 0.1) var turned_max_duration: float = 5.0
## The glass snaps to a useful angle when the hit was this close to it.
@export_range(0.0, 60.0, 1.0) var aim_help_degrees: float = 25.0
## A shot bounced by turned glass hurts enemies this much more.
@export_range(1.0, 4.0, 0.05) var turned_damage_multiplier: float = 1.5

@export_group("Glare")
@export_range(0.3, 3.0, 0.05) var glare_windup: float = 1.15
## The line stops following the player this long before it fires.
@export_range(0.1, 1.5, 0.05) var glare_lock_time: float = 0.45
@export_range(0.1, 3.0, 0.05) var glare_turn_rate: float = 2.2
@export_range(2.0, 20.0, 0.1) var glare_range: float = 11.0
@export_range(0.1, 2.0, 0.01) var glare_half_width: float = 0.45
@export_range(0.0, 100.0, 0.5) var glare_damage: float = 13.0
@export_range(0.0, 100.0, 0.5) var glare_turned_damage: float = 28.0
@export_range(0.1, 10.0, 0.1) var glare_cooldown: float = 2.6

@export_group("Openings")
@export_range(0.1, 8.0, 0.1) var cracked_duration: float = 3.2
@export_range(1.0, 4.0, 0.05) var cracked_damage_multiplier: float = 1.5
@export_range(0.1, 8.0, 0.1) var missed_duration: float = 1.4
@export_range(1.0, 4.0, 0.05) var missed_damage_multiplier: float = 1.35
