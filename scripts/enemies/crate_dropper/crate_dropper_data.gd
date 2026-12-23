class_name CrateDropperData
extends Resource
## Balancing for N6 The Crate-Dropper.

@export_group("Flight")
@export_range(1.0, 10.0, 0.1) var keep_distance: float = 4.6
@export_range(0.0, 2.0, 0.05) var hover_height: float = 0.75
## Climbs to this while aiming, so the load does not hide the player.
@export_range(0.0, 3.0, 0.05) var drop_height: float = 1.4
## Height offset while reloading: the hull hangs low enough to look as open as it is.
@export_range(-1.0, 1.0, 0.05) var reload_height: float = -0.7

@export_group("Drop")
@export_range(2.0, 15.0, 0.1) var trigger_range: float = 8.5
@export_range(0.3, 3.0, 0.05) var telegraph_duration: float = 1.15
## The landing disc follows the player until this moment, then locks.
@export_range(0.1, 3.0, 0.05) var lock_time: float = 0.7
@export_range(1.0, 15.0, 0.1) var glide_speed: float = 7.5
@export_range(0.1, 1.5, 0.02) var fall_duration: float = 0.34
@export_range(0.1, 2.0, 0.05) var release_duration: float = 0.5
@export_range(0.0, 10.0, 0.1) var drop_cooldown: float = 1.4
## Shortest gap between the drops of two drones.
@export_range(0.0, 5.0, 0.1) var drop_stagger: float = 1.6

@export_group("Crate")
@export_range(0.3, 4.0, 0.05) var crate_radius: float = 1.35
@export_range(0.0, 60.0, 1.0) var crate_damage: float = 18.0
@export_range(0.0, 100.0, 1.0) var crate_enemy_damage: float = 28.0
## Oldest crate crumbles when one more than this lands.
@export_range(1, 10, 1) var max_crates: int = 4

@export_group("Oil Barrel")
## Every n-th load is a barrel. 0 = never.
@export_range(0, 10, 1) var barrel_every: int = 3
@export_range(0.0, 60.0, 1.0) var barrel_damage: float = 14.0

@export_group("Jolted Loose")
## Damage taken while loaded that shakes the load off. A heavy hit does it at once.
@export_range(1.0, 100.0, 1.0) var jolt_damage: float = 26.0

@export_group("Reload")
@export_range(0.2, 6.0, 0.05) var reload_after_hit: float = 1.6
@export_range(0.2, 6.0, 0.05) var reload_after_miss: float = 2.5
@export_range(1.0, 3.0, 0.05) var reload_damage_multiplier: float = 1.35
