class_name PrismScarabData
extends Resource
## Balancing for The Prism-Scarab.

@export_group("Shell")
## Damage a light hit does to the closed shell.
@export_range(0.05, 1.0, 0.05) var shell_light_multiplier: float = 0.35
@export_range(0.05, 1.0, 0.05) var shell_heavy_multiplier: float = 0.8
## Poise damage that flips the shell open. Light hits count at a third.
@export_range(1.0, 300.0, 1.0) var flip_poise: float = 60.0
@export_range(0.1, 8.0, 0.1) var exposed_duration: float = 2.6
@export_range(1.0, 4.0, 0.05) var exposed_damage_multiplier: float = 1.6

@export_group("Prism cross")
@export_range(0.5, 10.0, 0.1) var trigger_distance: float = 4.4
@export_range(0.2, 3.0, 0.05) var open_windup: float = 0.95
@export_range(0.5, 8.0, 0.1) var burst_duration: float = 2.8
@export_range(5.0, 180.0, 1.0) var spin_degrees_per_second: float = 48.0
@export_range(1.0, 12.0, 0.1) var beam_length: float = 5.6
@export_range(0.05, 2.0, 0.01) var beam_half_width: float = 0.30
@export_range(0.0, 100.0, 0.5) var beam_damage: float = 11.0
## What the cross does to other enemies once the player has turned it.
@export_range(0.0, 100.0, 0.5) var turned_damage: float = 20.0
@export_range(0.1, 3.0, 0.05) var burn_interval: float = 0.8
@export_range(1.0, 4.0, 0.05) var open_damage_multiplier: float = 1.3
@export_range(0.1, 10.0, 0.1) var burst_cooldown: float = 3.4

@export_group("Turned by the player")
## Light hits needed to turn the open prism. One heavy hit is always enough.
@export_range(1, 6, 1) var hits_to_turn: int = 2
## How long a hit on the closed shell keeps it turned, for beams it splits.
@export_range(0.0, 10.0, 0.1) var turned_duration: float = 2.6
