class_name ScrapMagpieData
extends Resource
## Balancing for N13 The Scrap-Magpie.

@export_group("Flight")
@export_range(0.0, 3.0, 0.05) var flight_height: float = 1.05
## Circles the player at this distance while it has nothing to steal.
@export_range(1.0, 12.0, 0.1) var keep_distance: float = 5.5
@export_range(0.2, 2.0, 0.05) var loaded_speed: float = 0.8

@export_group("Stealing")
@export_range(2.0, 40.0, 0.5) var scrap_seek_range: float = 22.0
@export_range(0.2, 2.0, 0.05) var grab_duration: float = 0.6
## With no scrap about for this long it lands and digs some up.
@export_range(0.0, 10.0, 0.1) var scratch_after: float = 3.0
@export_range(0.3, 5.0, 0.1) var scratch_duration: float = 1.7

@export_group("Feeding")
@export_range(0.2, 2.0, 0.05) var feed_duration: float = 0.8
@export_range(2.0, 40.0, 0.5) var feed_seek_range: float = 18.0
## Never fattens more Compactors than this at once.
@export_range(0, 6, 1) var max_crammed: int = 2

@export_group("Scrap Bomb")
@export_range(2.0, 12.0, 0.1) var bomb_range: float = 6.0
@export_range(0.3, 3.0, 0.05) var bomb_windup: float = 1.0
## The landing disc follows the player until this moment, then locks.
@export_range(0.1, 3.0, 0.05) var bomb_lock_time: float = 0.6
@export_range(0.1, 1.5, 0.05) var bomb_flight: float = 0.4
@export_range(0.3, 4.0, 0.05) var bomb_radius: float = 1.5
@export_range(0.0, 60.0, 1.0) var bomb_damage: float = 14.0
## Shortest gap between the bombs of two magpies.
@export_range(0.0, 5.0, 0.1) var bomb_stagger: float = 1.6

@export_group("Hit While Loaded")
@export_range(0.0, 100.0, 1.0) var burst_damage: float = 26.0
@export_range(0.5, 6.0, 0.1) var burst_radius: float = 2.7

@export_group("Beak Stuck")
@export_range(0.2, 5.0, 0.05) var stuck_duration: float = 1.5
@export_range(1.0, 3.0, 0.05) var stuck_damage_multiplier: float = 1.35
## After pulling free it steers around cover for this long.
@export_range(0.0, 15.0, 0.5) var careful_time: float = 5.0
