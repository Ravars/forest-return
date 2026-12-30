class_name OasisEngineData
extends Resource
## Balancing for B4 — The Oasis Engine. Arrays hold one value per phase.

@export_group("Phases & Pacing")
@export_range(0.3, 0.9, 0.01) var phase2_hp_ratio: float = 0.65
@export_range(0.05, 0.5, 0.01) var phase3_hp_ratio: float = 0.30
@export var attack_gap: Array[float] = [1.0, 0.8, 0.7]
## Extra damage while a drill, a leaf or the whole machine is stuck.
@export_range(1.0, 2.0, 0.05) var opening_damage_multiplier: float = 1.25

@export_group("Poise")
@export_range(50.0, 600.0, 5.0) var poise_break_threshold: float = 240.0
@export_range(0.0, 1.0, 0.05) var poise_growth_per_stagger: float = 0.2
@export_range(0.0, 60.0, 1.0) var poise_decay_per_second: float = 8.0
@export_range(1.0, 6.0, 0.1) var stagger_duration: float = 3.4
@export_range(1.0, 3.0, 0.05) var stagger_damage_multiplier: float = 1.5

@export_group("Leaves")
@export var leaf_reach: float = 8.6
@export var sweep_windup: Array[float] = [1.15, 1.0, 1.0]
@export var sweep_time: Array[float] = [0.75, 0.65, 0.65]
@export var sweeps: Array[int] = [1, 1, 2]
## The leaf swings from this far on its own side of the front to as far on the other.
@export_range(60.0, 120.0, 1.0) var sweep_half_arc_degrees: float = 105.0
@export var sweep_damage: float = 18.0
@export var slam_windup: Array[float] = [1.0, 0.9, 0.85]
@export var slams: Array[int] = [1, 1, 2]
@export var slam_half_width: float = 1.1
@export var slam_damage: float = 18.0
## Phase 3: how long a leaf stays sunk in the mud after a double sweep.
@export var leaf_stuck_time: float = 2.2

@export_group("Drill")
@export var drill_track_time: Array[float] = [1.0, 0.9, 0.8]
@export var drill_lock_time: float = 0.65
@export var drill_strikes: Array[int] = [1, 1, 2]
@export var drill_radius: float = 2.1
@export var drill_damage: float = 24.0
@export var drill_stuck_time: float = 2.0

@export_group("Sandstorm (phase 2)")
## Attacks it makes in the storm before it overheats, and how long it then stands open.
@export var storm_attacks: int = 4
@export var storm_clear_time: float = 6.0

@export_group("Steam Jets (phase 2+)")
@export var jet_warning: float = 1.2
@export var jet_time: float = 4.2
@export var jet_count: Array[int] = [2, 3, 3]
@export var jet_degrees_per_second: Array[float] = [30.0, 34.0, 38.0]
@export var jet_reach: float = 12.5
@export var jet_half_width: float = 0.85
@export var jet_damage: float = 15.0

@export_group("Piston Slam")
@export var piston_windup: Array[float] = [1.1, 1.0, 0.9]
@export var piston_radius: float = 5.2
@export var piston_damage: float = 20.0
@export var piston_strokes: Array[int] = [1, 2, 2]
@export var piston_gap: float = 0.6
@export var ring_damage: float = 12.0

@export_group("Rain (phase 3)")
@export_range(0.3, 1.0, 0.05) var mud_speed: float = 0.75
@export var spout_drops: int = 6
@export var spout_volleys: int = 2
@export var drop_fall_time: float = 1.15
@export var drop_radius: float = 1.6
@export var drop_damage: float = 12.0

@export_group("Cinematics")
@export var intro_duration: float = 3.2
@export var storm_call_duration: float = 2.4
@export var tank_crack_duration: float = 2.6
@export var death_liberation_duration: float = 4.2


## Per-phase lookup that tolerates short arrays.
static func for_phase(values: Array, phase: int) -> Variant:
	return values[clampi(phase - 1, 0, values.size() - 1)]
