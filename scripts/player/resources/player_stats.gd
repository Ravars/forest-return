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
@export_range(1.0, 80.0, 0.5) var acceleration: float = 52.0
@export_range(1.0, 80.0, 0.5) var friction: float = 48.0
@export_range(1.0, 40.0, 0.5) var turn_speed: float = 20.0
@export_range(0.0, 50.0, 0.5) var gravity: float = 24.0

@export_group("Dash (Root-Step)")
@export_range(4.0, 30.0, 0.25) var dash_speed: float = 11.5
@export_range(5.0, 80.0, 1.0) var dash_friction: float = 34.0
@export_range(10.0, 120.0, 1.0) var dash_end_brake_friction: float = 65.0
@export_range(0.08, 1.0, 0.01) var dash_duration: float = 0.28
@export_range(0.05, 1.0, 0.01) var dash_iframe_duration: float = 0.24
@export_range(0.1, 3.0, 0.05) var dash_cooldown: float = 0.85

@export_group("HUD")
@export var dash_label: String = "ROOT-STEP"
## Icon of the charged heavy attack; empty keeps the hammer.
@export var heavy_icon: Texture2D
## Icon of the special; empty keeps the ground slam.
@export var special_icon: Texture2D

@export_group("Combat & Charge")
@export_range(0.05, 0.5, 0.01) var input_buffer_duration: float = 0.22
@export_range(0.1, 1.5, 0.05) var heavy_charge_start_duration: float = 0.30
@export_range(0.2, 3.0, 0.05) var heavy_max_charge_time: float = 1.10
@export_range(1.0, 3.0, 0.05) var heavy_max_charge_damage_multiplier: float = 1.85
@export_range(1.0, 20.0, 0.25) var special_cooldown: float = 6.0

## Releasing the maul within this window after full charge triggers a Perfect Timber-Breaker.
@export_range(0.0, 0.6, 0.01) var perfect_release_window: float = 0.24
@export_range(1.0, 2.0, 0.05) var perfect_release_damage_multiplier: float = 1.25
@export_range(0.0, 1.0, 0.05) var charge_move_speed_multiplier: float = 0.35
## Each enemy struck by a swing shaves this much off the Root-Slam cooldown.
@export_range(0.0, 2.0, 0.05) var special_refund_per_hit: float = 0.35
@export_range(0.0, 4.0, 0.1) var root_bind_duration: float = 1.3
@export_range(0.0, 10.0, 0.1) var projectile_reflect_radius: float = 4.4

@export_group("Aim Assist")
@export_range(0.0, 8.0, 0.1) var aim_assist_range: float = 3.8
@export_range(0.0, 90.0, 1.0) var aim_assist_half_angle: float = 50.0

@export_group("Perfect Dodge")
## Damage bonus on the next swing after dashing through an attack.
@export_range(1.0, 3.0, 0.05) var counter_damage_multiplier: float = 1.5
@export_range(0.0, 4.0, 0.1) var counter_window: float = 1.6

@export_group("Reactions & Lifecycle")
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.35
@export_range(0.1, 1.0, 0.01) var hit_light_duration: float = 0.22
@export_range(0.1, 1.5, 0.01) var hit_heavy_duration: float = 0.45
@export_range(0.2, 2.5, 0.05) var death_duration: float = 0.95
@export_range(0.2, 3.0, 0.05) var rebirth_duration: float = 1.40
