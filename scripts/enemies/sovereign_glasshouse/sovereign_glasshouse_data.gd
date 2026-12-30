class_name SovereignGlasshouseData
extends Resource
## Balancing for B3 — The Sovereign Glasshouse. Arrays hold one value per phase.

@export_group("Phases & Pacing")
@export_range(0.3, 0.9, 0.01) var phase2_hp_ratio: float = 0.60
@export_range(0.05, 0.5, 0.01) var phase3_hp_ratio: float = 0.25
@export var attacks_per_string: Array[int] = [2, 3, 3]
@export var attack_gap: Array[float] = [1.0, 0.8, 0.6]
@export_range(1.0, 5.0, 0.1) var vent_duration: float = 2.8
@export_range(1.0, 2.0, 0.05) var vent_damage_multiplier: float = 1.25

@export_group("Poise")
@export_range(50.0, 600.0, 5.0) var poise_break_threshold: float = 230.0
@export_range(0.0, 1.0, 0.05) var poise_growth_per_stagger: float = 0.2
@export_range(0.0, 60.0, 1.0) var poise_decay_per_second: float = 8.0
@export_range(1.0, 6.0, 0.1) var stagger_duration: float = 3.6
@export_range(1.0, 3.0, 0.05) var stagger_damage_multiplier: float = 1.5

@export_group("Sweeping Beam")
@export_range(0.5, 2.0, 0.05) var beam_charge: float = 1.05
@export var beam_sweep_duration: Array[float] = [1.8, 1.6, 1.45]
@export var beam_passes: Array[int] = [1, 2, 2]
## Pause and fresh warning between two passes.
@export_range(0.2, 1.5, 0.05) var beam_turnaround: float = 0.55
@export_range(20.0, 80.0, 1.0) var beam_half_arc_degrees: float = 55.0
@export_range(0.2, 1.2, 0.05) var beam_half_width: float = 0.5
@export var beam_damage: float = 18.0
## What its own light does to a tendril in the way.
@export var beam_tendril_damage: float = 45.0

@export_group("Shield Carousel")
@export var shield_health: float = 130.0
@export var carousel_duration: float = 7.5
@export var carousel_degrees_per_second: Array[float] = [36.0, 45.0, 52.0]
@export var sunburst_interval: Array[float] = [1.9, 1.7, 1.5]
@export var sunburst_damage: float = 14.0
@export_range(10.0, 45.0, 1.0) var shade_half_angle_degrees: float = 24.0
@export_range(1.0, 5.0, 0.1) var shield_break_stagger: float = 2.4
## Extra damage the boss takes for every broken shield.
@export_range(0.0, 0.5, 0.01) var shield_break_damage_bonus: float = 0.08

@export_group("Crush Slam")
@export var slam_trigger_range: float = 5.6
@export var slam_windup: Array[float] = [1.0, 0.9, 0.8]
@export var slam_radius: float = 5.0
@export var slam_damage: float = 22.0
@export var slam_rings: Array[int] = [1, 1, 2]
@export var shock_ring_damage: float = 12.0

@export_group("Sap Rain (phase 2+)")
@export var sap_globs_per_squeeze: Array[int] = [0, 3, 4]
@export var sap_fall_time: float = 1.15
@export var sap_radius: float = 1.6
@export var sap_damage: float = 13.0
@export var sap_puddle_tick_damage: float = 5.0

@export_group("Tendrils (phase 2+)")
@export var tendrils_per_call: Array[int] = [0, 2, 3]
@export var max_tendrils: Array[int] = [0, 3, 4]
@export var tendril_warning: float = 1.1
@export var tendril_erupt_radius: float = 1.7
@export var tendril_erupt_damage: float = 15.0
@export var tendril_snap_windup: float = 0.75
@export var tendril_snap_damage: float = 16.0
@export var tendril_reach: float = 4.3
@export var tendril_snap_width: float = 1.7
@export var tendril_stuck_time: float = 1.7
@export var tendril_rest_time: float = 1.5
## They only leave by themselves if nobody comes for them for this long: until then they ward the boss.
@export var tendril_lifetime: float = 60.0
## Every tendril is a root of the boss: tearing one out hurts it.
@export var root_tear_damage: float = 60.0
@export var root_tear_poise: float = 45.0
## No new tendrils for this long after the last one fell.
@export var ward_break_window: float = 16.0

@export_group("Solar Spokes (phase 2+)")
@export var spoke_volleys: Array[int] = [0, 2, 3]
@export var spoke_count: int = 8
@export var spoke_warning: Array[float] = [1.1, 1.05, 0.9]
@export var spoke_burn_time: float = 0.35
@export var spoke_half_width: float = 0.55
@export var spoke_damage: float = 16.0

@export_group("Solar Rotor (phase 3)")
@export var rotor_charge: float = 1.2
@export var rotor_duration: float = 6.0
@export var rotor_arms: int = 3
@export var rotor_degrees_per_second: float = 38.0
@export var rotor_damage: float = 15.0

@export_group("Vines (phase 3)")
@export var vine_trigger_range: float = 5.2
@export var vine_windup: float = 0.8
@export var vine_reach: float = 6.2
@export var vine_half_width: float = 0.8
@export var vine_damage: float = 12.0
## Rest of one vine after its lash, and the least time between two lashes.
@export var vine_rest: float = 4.0
@export var vine_gap: float = 1.6

@export_group("Cinematics")
@export var intro_duration: float = 3.2
@export var dome_crack_duration: float = 2.4
@export var dome_shatter_duration: float = 2.8
@export var death_liberation_duration: float = 4.2


## Per-phase lookup that tolerates short arrays.
static func for_phase(values: Array, phase: int) -> Variant:
	return values[clampi(phase - 1, 0, values.size() - 1)]
