class_name ValveMonkData
extends Resource
## Balancing for N17 The Valve-Monk.

@export_group("Keeping Away")
@export_range(1.0, 15.0, 0.1) var keep_distance: float = 6.5
@export_range(1.0, 20.0, 0.1) var cast_range: float = 10.5
@export_range(0.0, 15.0, 0.1) var cast_cooldown: float = 2.4
## Shortest gap between two monks starting a sequence.
@export_range(0.0, 10.0, 0.1) var cast_stagger: float = 4.0

@export_group("Vents")
@export_range(0.1, 3.0, 0.05) var grab_duration: float = 0.5
## Time from drawing the vents to the first blast.
@export_range(0.2, 4.0, 0.05) var first_delay: float = 1.1
@export_range(0.05, 2.0, 0.01) var ring_step: float = 0.28
@export_range(0.05, 2.0, 0.01) var row_step: float = 0.55
@export_range(0.3, 4.0, 0.05) var vent_radius: float = 1.3
@export_range(1.0, 8.0, 0.05) var ring_radius: float = 2.7
@export_range(1.0, 8.0, 0.05) var row_spacing: float = 2.7
@export_range(0.0, 60.0, 1.0) var player_damage: float = 14.0
## Hostile blasts hurt its own side as well, a little.
@export_range(0.0, 60.0, 1.0) var enemy_damage: float = 8.0
## Room vents this close join in.
@export_range(0.0, 20.0, 0.5) var room_vent_range: float = 9.0

@export_group("Turned Backwards")
## Damage during a sequence that turns the wheel round. A heavy hit does it at once.
@export_range(1.0, 100.0, 1.0) var turn_damage: float = 20.0
@export_range(0.05, 2.0, 0.05) var reverse_delay: float = 0.35
@export_range(0.02, 1.0, 0.01) var reverse_step: float = 0.14
@export_range(0.0, 100.0, 1.0) var reverse_damage: float = 26.0

@export_group("Wheel Spins Free")
@export_range(0.2, 6.0, 0.05) var spin_duration: float = 1.5
@export_range(0.2, 6.0, 0.05) var spin_duration_turned: float = 2.4
@export_range(1.0, 3.0, 0.05) var spin_damage_multiplier: float = 1.4
