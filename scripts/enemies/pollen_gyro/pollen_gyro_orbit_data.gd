class_name PollenGyroOrbitData
extends Resource
## Tunable combat parameters for N2 — The Pollen-Gyro (Floor 3 orbiting ring shooter).

@export var preferred_min_range: float = 6.0
@export var preferred_max_range: float = 11.5
@export var fire_range: float = 15.5
@export var pod_count: int = 4
@export var pod_hp: float = 18.0
@export var broken_pods_for_recoil: int = 2
@export var idle_orbit_radius: float = 1.95
@export var contract_orbit_radius: float = 1.05
@export var orbit_height: float = 1.35
@export var orbit_spin_speed_rad: float = 2.4
@export var contract_spin_multiplier: float = 2.6
@export var contract_duration: float = 0.6
@export var burst_duration: float = 0.7
@export var shots_per_active_pod: int = 2
@export var ring_projectile_speed: float = 8.5
@export var ring_projectile_damage: float = 12.0
@export var ring_projectile_lifetime: float = 2.6
@export var recoil_duration: float = 1.25
@export var attack_cooldown: float = 2.0
