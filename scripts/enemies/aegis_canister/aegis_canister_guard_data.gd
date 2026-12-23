class_name AegisCanisterGuardData
extends Resource
## Balancing for the Aegis-Canister's shield wall, escort behaviour and shove.

@export_group("Shield Wall")
@export_range(1.0, 8.0, 0.1) var shield_width: float = 3.5
@export_range(0.5, 4.0, 0.05) var shield_height: float = 1.95
@export_range(0.5, 4.0, 0.05) var shield_offset: float = 1.30
## Poise damage from heavy hits needed to shatter the wall. Light hits never wear it down.
@export_range(1.0, 300.0, 1.0) var shield_strength: float = 60.0
## Seconds without a heavy hit before the wall is whole again.
@export_range(0.5, 20.0, 0.1) var strength_regen_delay: float = 5.0

@export_group("Block Spark")
@export_range(0.0, 50.0, 0.5) var spark_damage: float = 3.0
@export_range(0.0, 20.0, 0.5) var spark_knockback: float = 5.0
@export_range(0.0, 3.0, 0.05) var spark_interval: float = 0.45

@export_group("Escort")
## Fixed turn speed in radians per second. Low on purpose: circling the wall beats it.
@export_range(0.1, 6.0, 0.05) var guard_turn_rate: float = 1.15
@export_range(0.5, 6.0, 0.1) var ward_distance: float = 2.4
@export_range(1.0, 30.0, 0.5) var ward_search_radius: float = 20.0
## Never rolls closer to the player than this, so the wall cannot pin anyone.
@export_range(1.0, 8.0, 0.1) var min_player_distance: float = 2.7
@export_range(0.1, 2.0, 0.05) var arrive_distance: float = 0.40

@export_group("Shield Pulse")
@export_range(0.5, 6.0, 0.1) var pulse_reach: float = 2.5
@export_range(0.1, 2.0, 0.01) var pulse_windup: float = 0.75
@export_range(0.2, 3.0, 0.01) var pulse_duration: float = 1.25
@export_range(0.0, 100.0, 0.5) var pulse_damage: float = 11.0
@export_range(0.0, 30.0, 0.5) var pulse_launch: float = 11.0
@export_range(0.1, 15.0, 0.1) var pulse_cooldown: float = 3.6

@export_group("Guard Break")
@export_range(0.2, 6.0, 0.05) var break_duration: float = 2.0
@export_range(1.0, 4.0, 0.05) var break_damage_multiplier: float = 1.4
@export_range(1.0, 4.0, 0.05) var back_damage_multiplier: float = 1.25
## Minimum time between flinches, so flank hits hurt without freezing it forever.
@export_range(0.0, 3.0, 0.05) var hit_react_interval: float = 0.9
