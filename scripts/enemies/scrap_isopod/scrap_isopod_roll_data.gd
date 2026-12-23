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
## The last wall hit ends the roll: it crashes and flips open.
@export_range(1, 5, 1) var max_wall_bounces: int = 3
## Each ricochet multiplies the roll speed by this.
@export_range(1.0, 1.5, 0.01) var bounce_speed_gain: float = 1.12
## How far the second and later ricochets may bend towards the player.
@export_range(0.0, 60.0, 1.0) var bounce_homing_degrees: float = 28.0
@export_range(0.05, 1.0, 0.05) var wall_bounce_duration: float = 0.25
@export_range(0.05, 1.0, 0.05) var deflect_duration: float = 0.20
@export_range(0.05, 0.9, 0.05) var wall_normal_dot_threshold: float = 0.20

@export_group("Batted Back")
## A light frontal hit knocks the ball away; until its next wall it hurts other enemies instead of the player.
@export_range(5.0, 30.0, 0.5) var batted_speed: float = 17.0
@export_range(0.0, 100.0, 1.0) var batted_damage: float = 26.0
@export_range(0.0, 200.0, 1.0) var batted_poise: float = 45.0
@export_range(0.5, 2.5, 0.05) var batted_hit_radius: float = 1.2

@export_group("Shell Slam")
@export_range(1.0, 8.0, 0.1) var slam_trigger_range: float = 3.0
@export_range(0.1, 2.0, 0.05) var slam_curl_duration: float = 0.45
@export_range(0.1, 2.0, 0.05) var slam_air_duration: float = 0.45
@export_range(0.0, 5.0, 0.1) var slam_hop_distance: float = 1.8
@export_range(0.0, 5.0, 0.1) var slam_hop_height: float = 1.9
@export_range(0.5, 6.0, 0.1) var slam_radius: float = 2.6
@export_range(1.0, 100.0, 1.0) var slam_damage: float = 14.0
@export_range(0.1, 3.0, 0.05) var slam_recovery_duration: float = 0.95
@export_range(0.0, 15.0, 0.1) var slam_cooldown: float = 2.4

@export_group("Dizzy Punish Window")
@export_range(0.5, 5.0, 0.1) var uncurl_dizzy_duration: float = 1.50
## Bonus damage multiplier while flipped/dizzy exposing soft olive underbelly.
@export_range(1.0, 3.0, 0.05) var dizzy_damage_multiplier: float = 1.30
