class_name ScrapIsopodRollData
extends EnemyAttackData
## Balancing Resource for The Scrap-Isopod's Armored Curl, Pinball Ricochet,
## Frontal Deflection, and Forced Dizzy Uncurl punish loop.

@export_group("Curl & Launch")
@export_range(0.1, 2.0, 0.05) var curl_enter_duration: float = 0.45
@export_range(0.1, 2.0, 0.05) var charge_windup_duration: float = 0.35
@export_range(3.0, 30.0, 0.25) var roll_speed: float = 13.0
@export_range(0.5, 10.0, 0.25) var max_roll_duration: float = 3.5

@export_group("Ricochet & Deflect")
@export_range(1, 5, 1) var max_wall_bounces: int = 2
@export_range(0.05, 1.0, 0.05) var wall_bounce_duration: float = 0.25
@export_range(0.05, 1.0, 0.05) var deflect_duration: float = 0.20
@export_range(0.05, 0.9, 0.05) var wall_normal_dot_threshold: float = 0.20

@export_group("Dizzy Punish Window")
@export_range(0.5, 5.0, 0.1) var uncurl_dizzy_duration: float = 1.50
## Bonus damage multiplier while flipped/dizzy exposing soft olive underbelly.
@export_range(1.0, 3.0, 0.05) var dizzy_damage_multiplier: float = 1.30
