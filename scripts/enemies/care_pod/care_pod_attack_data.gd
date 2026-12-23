class_name CarePodAttackData
extends EnemyAttackData
## Balancing Resource for The Care-Pod's Evasive Tripod Hop & 6-Seed Radial Thorn Nova.

@export_group("Radial Thorn-Seed Nova")
@export_range(3, 12, 1) var projectile_count: int = 6
@export_range(1.0, 20.0, 0.25) var projectile_speed: float = 5.2
@export_range(0.5, 10.0, 0.25) var projectile_lifetime: float = 3.5
@export_range(0.0, 0.5, 0.01) var nova_release_time: float = 0.12
@export_range(0.1, 1.5, 0.05) var nova_recovery_duration: float = 0.35
@export_range(0.5, 5.0, 0.1) var danger_ring_radius: float = 2.2
@export var projectile_scene: PackedScene

@export_group("Rooting Seeds")
## Seeds of the first nova that take root just behind the player instead of flying on.
@export_range(0, 6, 1) var root_seeds: int = 2
@export_range(0.0, 6.0, 0.1) var root_overshoot: float = 1.6
@export_range(1.0, 10.0, 0.25) var root_min_distance: float = 2.75
@export_range(2.0, 16.0, 0.25) var root_max_distance: float = 8.5
@export_range(0.1, 2.0, 0.05) var sprout_delay: float = 0.55
@export_range(0.3, 3.0, 0.05) var sprout_radius: float = 1.2
@export_range(0.0, 50.0, 1.0) var sprout_damage: float = 9.0

@export_group("Second Nova")
## At or below this share of its health it fires again, turned to cover the first nova's gaps.
@export_range(0.0, 1.0, 0.05) var second_nova_health_ratio: float = 0.5
@export_range(0.2, 2.0, 0.05) var second_nova_delay: float = 0.5
@export_range(0.0, 90.0, 1.0) var second_nova_turn_degrees: float = 30.0

@export_group("Kick The Pod")
## Lighter hits that add up to this poise damage during one hiss launch it as well.
@export_range(1.0, 100.0, 1.0) var kick_poise: float = 22.0
@export_range(1.0, 12.0, 0.25) var kick_distance: float = 5.5
@export_range(0.1, 1.5, 0.05) var kick_air_duration: float = 0.45
@export_range(0.1, 4.0, 0.1) var kick_arc_height: float = 1.1
@export_range(0.5, 2.0, 0.05) var kick_contact_radius: float = 1.1
@export_range(0.5, 5.0, 0.1) var pop_radius: float = 2.4
@export_range(0.0, 100.0, 1.0) var pop_damage: float = 26.0
@export_range(0.0, 100.0, 1.0) var pop_seed_damage: float = 14.0
@export_range(0.0, 100.0, 1.0) var pop_self_damage: float = 14.0

@export_group("Out Of Steam")
@export_range(1, 6, 1) var evade_hops_before_steam_out: int = 3
## Seconds of standing still that make it forget earlier hops.
@export_range(0.5, 10.0, 0.25) var hop_chain_reset: float = 2.5
@export_range(0.3, 4.0, 0.1) var steam_out_duration: float = 1.2
@export_range(1.0, 3.0, 0.05) var steam_out_damage_multiplier: float = 1.3

@export_group("Tripod Hop Repositioning")
@export_range(1.0, 12.0, 0.25) var evade_trigger_range: float = 4.2
@export_range(1.5, 15.0, 0.25) var reposition_interval: float = 5.5
@export_range(0.1, 1.0, 0.05) var hop_takeoff_duration: float = 0.25
@export_range(0.2, 1.5, 0.05) var hop_air_duration: float = 0.55
@export_range(0.5, 6.0, 0.25) var hop_arc_height: float = 2.6
@export_range(2.0, 14.0, 0.25) var hop_distance: float = 6.0
@export_range(0.1, 1.0, 0.05) var hop_land_duration: float = 0.25
