class_name PlayerStats
extends Resource
## Balancing Resource for playable forms (Tank / Strong, Mid, Fast).

@export_group("Identity")
@export var form_id: StringName = &"tank_strong"
@export var display_name: String = "The Tank (Strong Form)"

@export_group("Vitals")
@export_range(10.0, 2000.0, 5.0) var max_health: float = 140.0

@export_group("Locomotion")
@export_range(1.0, 20.0, 0.1) var move_speed: float = 5.4
@export_range(1.0, 80.0, 0.5) var acceleration: float = 28.0
@export_range(1.0, 80.0, 0.5) var friction: float = 26.0
@export_range(1.0, 40.0, 0.5) var turn_speed: float = 14.0
@export_range(0.0, 50.0, 0.5) var gravity: float = 24.0

@export_group("Dash (Root-Step)")
@export_range(4.0, 30.0, 0.25) var dash_speed: float = 11.5
@export_range(5.0, 80.0, 1.0) var dash_friction: float = 34.0
@export_range(10.0, 120.0, 1.0) var dash_end_brake_friction: float = 65.0
@export_range(0.08, 1.0, 0.01) var dash_duration: float = 0.28
@export_range(0.05, 1.0, 0.01) var dash_iframe_duration: float = 0.24
@export_range(0.1, 3.0, 0.05) var dash_cooldown: float = 0.85

@export_group("Combat & Charge")
@export_range(0.05, 0.5, 0.01) var input_buffer_duration: float = 0.22
@export_range(0.1, 1.5, 0.05) var heavy_charge_start_duration: float = 0.30
@export_range(0.2, 3.0, 0.05) var heavy_max_charge_time: float = 1.10
@export_range(1.0, 3.0, 0.05) var heavy_max_charge_damage_multiplier: float = 1.85
@export_range(1.0, 20.0, 0.25) var special_cooldown: float = 6.0

@export_group("Reactions & Lifecycle")
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.35
@export_range(0.1, 1.0, 0.01) var hit_light_duration: float = 0.22
@export_range(0.1, 1.5, 0.01) var hit_heavy_duration: float = 0.45
@export_range(0.2, 2.5, 0.05) var death_duration: float = 0.95
@export_range(0.2, 3.0, 0.05) var rebirth_duration: float = 1.40
