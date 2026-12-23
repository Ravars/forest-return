class_name ConduitCentipedeData
extends Resource
## Balancing Resource for B2 — The Conduit-Centipede (Floor 2 Boss).
## Arrays hold one value per phase: [phase 1, phase 2, frenzy].

@export_group("Phases & Rhythm")
@export_range(0.1, 0.9, 0.05) var phase2_hp_ratio: float = 0.50
@export_range(0.05, 0.6, 0.05) var frenzy_hp_ratio: float = 0.25
## Attacks thrown back to back before the boss has to stop and vent.
@export var attacks_per_string: Array[int] = [2, 3, 4]
## Pause between attacks inside a string.
@export var attack_gap: Array[float] = [0.60, 0.38, 0.22]
## Length of the venting window that ends every string: the reliable punish.
@export var winded_duration: Array[float] = [1.5, 1.7, 1.9]
@export_range(0.0, 1.0, 0.05) var winded_bonus_damage: float = 0.15

@export_group("Armour Plates")
@export_range(10.0, 300.0, 5.0) var plate_health: float = 150.0
@export_range(0.0, 0.5, 0.01) var plate_break_damage_bonus: float = 0.10
@export_range(0.2, 1.5, 0.05) var segment_break_recoil_duration: float = 0.70

@export_group("Poise & Stagger")
@export_range(30.0, 400.0, 5.0) var poise_break_threshold: float = 280.0
## Every stagger makes the next one this much harder to earn.
@export_range(0.0, 1.0, 0.05) var poise_growth_per_stagger: float = 0.40
@export_range(0.0, 60.0, 1.0) var poise_decay_per_second: float = 8.0
@export_range(0.5, 4.0, 0.1) var stagger_overheat_duration: float = 2.40
@export_range(1.0, 2.5, 0.05) var stagger_damage_multiplier: float = 1.45

@export_group("Mandible Snap Lunge")
@export_range(2.0, 14.0, 0.2) var mandible_trigger_range: float = 9.5
@export var mandible_windup: Array[float] = [0.62, 0.54, 0.46]
@export var mandible_chain: Array[int] = [1, 2, 3]
## Follow-up snaps in a chain use this much of the first windup.
@export_range(0.4, 1.0, 0.05) var mandible_chain_windup_scale: float = 0.75
@export_range(0.1, 0.8, 0.01) var mandible_active_time: float = 0.34
@export_range(6.0, 40.0, 0.5) var mandible_lunge_speed: float = 19.0
@export_range(6.0, 80.0, 1.0) var mandible_lunge_friction: float = 36.0
@export_range(8.0, 45.0, 1.0) var mandible_damage: float = 18.0
@export_range(1.0, 12.0, 0.1) var mandible_cooldown: float = 2.6

@export_group("Tail Pincer Sweep")
@export_range(2.0, 9.0, 0.2) var tail_trigger_range: float = 5.4
@export var tail_windup: Array[float] = [0.58, 0.50, 0.44]
@export_range(0.1, 0.8, 0.01) var tail_active_time: float = 0.30
@export_range(0.0, 12.0, 0.5) var tail_follow_up_step_speed: float = 7.0
@export_range(8.0, 45.0, 1.0) var tail_damage: float = 16.0
@export_range(1.0, 12.0, 0.1) var tail_cooldown: float = 3.4

@export_group("Acid")
@export_range(0.5, 2.0, 0.05) var acid_vent_duration: float = 1.20
@export_range(0.2, 1.2, 0.05) var acid_vent_windup: float = 0.55
@export_range(1.2, 3.5, 0.1) var acid_vent_radius: float = 2.1
@export_range(2.0, 10.0, 0.5) var acid_vent_tick_damage: float = 7.0
@export_range(2.0, 20.0, 0.2) var acid_vent_cooldown: float = 9.0
## Extra puddles aimed at the players on top of one per intact nozzle plate.
@export var acid_vent_aimed_clouds: Array[int] = [0, 1, 2]
@export var acid_spit_waves: Array[int] = [1, 2, 3]
@export var acid_spit_globs: Array[int] = [3, 5, 5]
@export_range(4.0, 40.0, 1.0) var acid_spit_spread_degrees: float = 15.0
@export_range(3.0, 20.0, 0.5) var acid_spit_speed: float = 8.5
@export_range(2.0, 30.0, 1.0) var acid_spit_damage: float = 8.0
@export_range(1.0, 16.0, 0.2) var acid_spit_cooldown: float = 5.0

@export_group("Coil Shield")
@export_range(0.8, 4.0, 0.1) var coil_shield_duration: float = 1.90
@export_range(0.2, 0.8, 0.05) var coil_shield_damage_multiplier: float = 0.45
@export_range(8.0, 50.0, 1.0) var coil_nova_damage: float = 22.0
@export_range(0.5, 3.0, 0.1) var coil_break_recoil_duration: float = 1.60
@export_range(3.0, 20.0, 0.5) var coil_shield_cooldown: float = 11.0

@export_group("Slither Rush & Wall Crash")
@export_range(0.3, 1.5, 0.05) var rush_windup: float = 0.75
@export_range(5.0, 20.0, 0.5) var rush_speed: float = 11.5
@export_range(3.0, 10.0, 0.1) var rush_ring_radius: float = 6.6
@export var rush_sweep_degrees: Array[float] = [190.0, 260.0, 320.0]
@export_range(8.0, 45.0, 1.0) var rush_damage: float = 16.0
@export_range(3.0, 24.0, 0.5) var rush_cooldown: float = 12.0
@export_range(0.5, 4.0, 0.1) var wall_crash_duration: float = 2.0
@export_range(1.0, 2.5, 0.05) var wall_crash_damage_multiplier: float = 1.35
## After a crash the boss avoids charging for this long, so walls are not a free loop.
@export_range(0.0, 20.0, 0.5) var crash_charge_lockout: float = 9.0

@export_group("Phase 2 — Pipe Dive & Erupt Ambush")
@export_range(0.4, 1.8, 0.05) var pipe_dive_duration: float = 0.90
@export var geyser_count: Array[int] = [0, 3, 5]
@export_range(0.2, 1.5, 0.05) var geyser_interval: float = 0.48
@export_range(0.3, 1.5, 0.05) var geyser_delay: float = 0.80
@export_range(0.8, 4.0, 0.1) var geyser_radius: float = 1.9
@export_range(4.0, 40.0, 1.0) var geyser_damage: float = 12.0
## Time between the final crimson marker appearing and the boss surfacing on it.
@export_range(0.3, 2.0, 0.05) var ambush_warning: float = 0.85
@export_range(0.4, 1.8, 0.05) var pipe_erupt_duration: float = 1.05
@export_range(0.1, 0.6, 0.01) var pipe_erupt_hitbox_start: float = 0.18
@export_range(0.2, 0.8, 0.01) var pipe_erupt_hitbox_end: float = 0.52
@export_range(12.0, 50.0, 1.0) var pipe_erupt_damage: float = 22.0
## Expanding rings thrown out by the eruption; dash through them.
@export var erupt_shock_rings: Array[int] = [0, 1, 2]
@export_range(4.0, 40.0, 1.0) var shock_ring_damage: float = 12.0
@export_range(3.0, 25.0, 0.5) var pipe_ambush_cooldown: float = 13.0

@export_group("Liberation Ending")
@export_range(1.0, 4.0, 0.1) var death_liberation_duration: float = 1.80


## Per-phase lookup that tolerates short arrays.
static func for_phase(values: Array, phase: int) -> Variant:
	return values[clampi(phase - 1, 0, values.size() - 1)]
