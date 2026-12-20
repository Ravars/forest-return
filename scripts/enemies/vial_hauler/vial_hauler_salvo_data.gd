class_name VialHaulerSalvoData
extends EnemyAttackData
## Balancing Resource for 09 — The Vial-Hauler's 3-flask chemical salvo,
## corrosive mist clouds, and Critical Back-Hit Rack Explosion chain reaction.

@export_group("Range & Kiting")
@export_range(2.0, 10.0, 0.1) var retreat_distance: float = 5.0
@export_range(3.0, 16.0, 0.1) var preferred_distance: float = 8.2
@export_range(4.0, 18.0, 0.1) var max_throw_range: float = 12.5

@export_group("Triple-Flask Salvo")
@export_range(0.2, 1.5, 0.05) var salvo_windup_duration: float = 0.60
@export_range(0.3, 1.5, 0.05) var salvo_throw_duration: float = 0.75
@export_range(0.2, 1.2, 0.05) var salvo_reload_duration: float = 0.50
@export_range(1, 5, 1) var salvo_count: int = 3
@export_range(1.0, 4.5, 0.1) var salvo_line_spacing: float = 2.4
@export_range(0.3, 1.5, 0.05) var flask_flight_time: float = 0.65
@export_range(1.0, 6.0, 0.1) var flask_arc_height: float = 3.6
@export_range(4.0, 30.0, 1.0) var flask_impact_damage: float = 10.0

@export_group("Corrosive Mist Hazard")
@export_range(1.0, 4.0, 0.1) var mist_radius: float = 1.9
@export_range(1.5, 10.0, 0.25) var mist_duration: float = 4.5
@export_range(2.0, 20.0, 0.5) var mist_tick_damage: float = 6.0

@export_group("Critical Back-Hit (Rack Explode)")
@export_range(0.2, 1.5, 0.05) var rack_explode_stagger_duration: float = 0.70
@export_range(2.0, 8.0, 0.2) var rack_explode_radius: float = 4.8
@export_range(10.0, 80.0, 2.0) var rack_explode_enemy_damage: float = 30.0
@export_range(0.0, 50.0, 1.0) var rack_explode_self_bonus_damage: float = 18.0
@export_range(1.0, 2.0, 0.05) var panic_speed_multiplier: float = 1.45
