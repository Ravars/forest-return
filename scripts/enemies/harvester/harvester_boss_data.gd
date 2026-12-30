class_name HarvesterBossData
extends Resource
## Master balancing Resource for Floor 1 Boss: B1 — The Harvester.
## Arrays hold one value per phase: Phase 1 (100%), Phase 2 (50%, furnace open), Phase 3 (25%, frenzy).

@export_group("Phases & Pacing")
@export_range(0.5, 4.0, 0.05) var intro_duration: float = 2.60
@export_range(0.1, 0.9, 0.05) var phase2_hp_ratio: float = 0.50
@export_range(0.05, 0.8, 0.05) var frenzy_hp_ratio: float = 0.25
## Attacks performed in a row before the boss has to vent.
@export var attacks_per_string: Array[int] = [2, 3, 4]
## Pause between two attacks of the same string.
@export var attack_gap: Array[float] = [0.75, 0.50, 0.32]
## Length of the venting window after a string: the player's main opening.
@export var winded_duration: Array[float] = [1.9, 1.9, 2.0]
@export_range(1.0, 2.0, 0.05) var winded_damage_multiplier: float = 1.15
@export_range(1.0, 5.0, 0.1) var death_liberation_duration: float = 3.0

@export_group("Breakable Parts")
@export_range(10.0, 300.0, 5.0) var part_health: float = 95.0
@export_range(0.0, 0.5, 0.01) var part_break_damage_bonus: float = 0.10
@export_range(0.2, 2.0, 0.05) var part_break_recoil_duration: float = 0.85
## With the boiler jacket gone, venting takes this much longer.
@export_range(1.0, 2.0, 0.05) var broken_boiler_vent_scale: float = 1.40

@export_group("Poise & Overheat")
@export_range(20.0, 500.0, 5.0) var poise_max: float = 210.0
@export_range(0.0, 1.0, 0.05) var poise_growth_per_stagger: float = 0.35
@export_range(0.0, 60.0, 1.0) var poise_decay_per_second: float = 8.0
@export_range(0.5, 4.0, 0.05) var overheat_stagger_duration: float = 2.40
@export_range(1.0, 2.5, 0.05) var overheat_damage_multiplier: float = 1.45

@export_group("Crane Sweep")
@export_range(2.0, 12.0, 0.1) var crane_sweep_range: float = 5.0
@export_range(2.0, 8.0, 0.1) var crane_sweep_radius: float = 4.6
@export_range(40.0, 170.0, 5.0) var crane_sweep_arc_degrees: float = 150.0
@export var crane_sweep_windup: Array[float] = [0.85, 0.74, 0.64]
@export_range(0.0, 0.5, 0.01) var crane_sweep_hitbox_start: float = 0.08
@export_range(0.1, 0.55, 0.01) var crane_sweep_hitbox_end: float = 0.30
## Warning time of the backhand that follows the sweep from Phase 2 on.
@export var crane_reverse_windup: Array[float] = [0.60, 0.55, 0.45]
@export_range(5.0, 100.0, 1.0) var crane_sweep_damage: float = 20.0
@export_range(2.0, 25.0, 0.5) var crane_sweep_knockback: float = 11.0
@export_range(0.5, 12.0, 0.1) var crane_sweep_cooldown: float = 3.0

@export_group("Crusher Slam")
@export_range(1.5, 10.0, 0.1) var crusher_slam_range: float = 4.4
@export_range(1.0, 5.0, 0.1) var crusher_slam_radius: float = 2.5
@export var crusher_slam_windup: Array[float] = [0.72, 0.62, 0.54]
@export_range(0.05, 0.5, 0.01) var crusher_slam_active_time: float = 0.16
@export_range(5.0, 100.0, 1.0) var crusher_slam_damage: float = 24.0
@export_range(2.0, 25.0, 0.5) var crusher_slam_knockback: float = 12.0
@export_range(0.5, 12.0, 0.1) var crusher_slam_cooldown: float = 3.6
## Shock ring released by the slam from Phase 2 on.
@export_range(2.0, 40.0, 1.0) var shock_ring_damage: float = 11.0

@export_group("Missile Barrage")
@export_range(2.0, 18.0, 0.1) var missile_trigger_min_range: float = 4.0
@export var missile_count: Array[int] = [4, 4, 6]
## Missiles left once the pod's armour is broken.
@export_range(0, 8, 1) var broken_pod_missile_count: int = 2
@export_range(2.0, 20.0, 0.25) var missile_speed: float = 8.5
@export_range(0.5, 10.0, 0.1) var missile_turn_rate: float = 2.4
@export_range(1.0, 10.0, 0.25) var missile_lifetime: float = 4.0
@export_range(5.0, 80.0, 1.0) var missile_damage: float = 11.0
@export_range(1.0, 16.0, 0.1) var missile_cooldown: float = 6.0
@export var missile_scene: PackedScene

@export_group("Tread Charge & Wall Crash")
@export_range(1.0, 10.0, 0.1) var charge_min_range: float = 3.2
@export_range(0.4, 1.8, 0.05) var charge_windup: float = 0.85
## Fraction of the windup during which the boss still tracks its target.
@export_range(0.1, 0.95, 0.05) var charge_track_fraction: float = 0.65
@export_range(5.0, 20.0, 0.5) var charge_speed: float = 12.0
@export_range(4.0, 20.0, 0.5) var charge_distance: float = 11.0
@export var charge_count: Array[int] = [1, 1, 2]
@export_range(5.0, 60.0, 1.0) var charge_damage: float = 22.0
@export_range(2.0, 25.0, 0.5) var charge_knockback: float = 13.0
@export_range(2.0, 24.0, 0.5) var charge_cooldown: float = 8.0
@export_range(0.5, 4.0, 0.1) var wall_crash_duration: float = 2.20
@export_range(1.0, 2.5, 0.05) var wall_crash_damage_multiplier: float = 1.35

@export_group("Slag Mortar")
@export var slag_count: Array[int] = [3, 5, 7]
@export_range(0.5, 2.5, 0.05) var slag_flight_time: float = 1.05
@export_range(0.8, 4.0, 0.1) var slag_radius: float = 1.6
@export_range(4.0, 40.0, 1.0) var slag_impact_damage: float = 14.0
@export_range(1.0, 20.0, 1.0) var slag_pool_tick_damage: float = 5.0
@export_range(0.5, 10.0, 0.25) var slag_pool_lifetime: float = 3.25
@export_range(2.0, 24.0, 0.5) var slag_cooldown: float = 9.0

@export_group("Phase 2: Furnace Opening")
@export_range(0.5, 3.0, 0.05) var phase2_transition_duration: float = 1.80
@export_range(0.0, 25.0, 0.5) var phase2_pushback_force: float = 12.0
@export_range(2.0, 12.0, 0.5) var phase2_pushback_radius: float = 6.5

@export_group("Phase 2: Vacuum Pull & Furnace Slam")
@export_range(0.5, 5.0, 0.1) var vacuum_pull_duration: float = 2.40
## The player walks at 5.4 m/s, so staying out needs movement but not a dash.
@export var vacuum_pull_strength: Array[float] = [4.2, 4.2, 4.7]
@export_range(1.5, 6.0, 0.1) var vacuum_close_trigger_distance: float = 2.9
@export_range(2.0, 24.0, 0.25) var vacuum_cooldown: float = 12.0
@export_range(0.2, 1.5, 0.05) var furnace_slam_windup: float = 0.55
@export_range(0.05, 0.6, 0.01) var furnace_slam_active_time: float = 0.18
@export_range(1.0, 7.0, 0.1) var furnace_slam_radius: float = 4.2
@export_range(5.0, 100.0, 1.0) var furnace_slam_damage: float = 26.0
@export_range(2.0, 25.0, 0.5) var furnace_slam_knockback: float = 13.0
## A heavy hit into the open furnace chokes it once the intake has run this long.
@export_range(0.0, 2.0, 0.05) var furnace_choke_delay: float = 0.40

@export_group("Phase 2: Flame Sweep")
@export_range(0.4, 2.0, 0.05) var flame_windup: float = 1.00
@export_range(2.0, 12.0, 0.1) var flame_range: float = 7.4
@export_range(5.0, 45.0, 1.0) var flame_half_angle: float = 15.0
@export_range(20.0, 160.0, 5.0) var flame_sweep_degrees: float = 115.0
@export_range(20.0, 160.0, 5.0) var flame_sweep_speed: float = 62.0
## Passes over the fan; the frenzy sweeps back again.
@export var flame_passes: Array[int] = [1, 1, 2]
@export_range(1.0, 30.0, 1.0) var flame_tick_damage: float = 7.0
@export_range(0.1, 1.0, 0.05) var flame_tick_interval: float = 0.35
@export_range(2.0, 24.0, 0.5) var flame_cooldown: float = 10.0

@export_group("Phase 2: Heated Floor Grates")
@export_range(0.5, 10.0, 0.1) var heated_grate_cooldown: float = 4.2
@export_range(0.2, 2.0, 0.05) var heated_grate_warn_duration: float = 0.95
@export_range(0.3, 3.0, 0.05) var heated_grate_active_duration: float = 1.10
@export_range(5.0, 60.0, 1.0) var heated_grate_damage: float = 10.0


## Value for a 1-based `phase` out of a per-phase array.
static func for_phase(values: Array, phase: int) -> Variant:
	return values[clampi(phase - 1, 0, values.size() - 1)]
