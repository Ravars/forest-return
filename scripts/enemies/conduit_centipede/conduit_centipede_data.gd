class_name ConduitCentipedeData
extends Resource
## Balancing Resource for B2 — The Conduit-Centipede (Floor 2 Boss).

@export_group("Phases & Breaks")
@export_range(0.1, 0.9, 0.05) var phase2_hp_ratio: float = 0.50
@export_range(30.0, 200.0, 5.0) var poise_break_threshold: float = 70.0
@export_range(0.5, 3.0, 0.1) var stagger_overheat_duration: float = 1.20
@export_range(1.0, 2.5, 0.05) var stagger_damage_multiplier: float = 1.45
@export_range(0.2, 1.5, 0.05) var segment_break_recoil_duration: float = 0.55

@export_group("Mandible Snap Lunge")
@export_range(2.0, 10.0, 0.2) var mandible_trigger_range: float = 6.2
@export_range(0.3, 1.5, 0.05) var mandible_duration: float = 0.65
@export_range(0.1, 0.5, 0.01) var mandible_hitbox_start: float = 0.24
@export_range(0.2, 0.6, 0.01) var mandible_hitbox_end: float = 0.48
@export_range(8.0, 45.0, 1.0) var mandible_damage: float = 22.0
@export_range(1.0, 8.0, 0.1) var mandible_cooldown: float = 2.6

@export_group("Tail Pincer Sweep")
@export_range(2.0, 9.0, 0.2) var tail_trigger_range: float = 5.4
@export_range(0.4, 1.5, 0.05) var tail_duration: float = 0.85
@export_range(0.2, 0.6, 0.01) var tail_hitbox_start: float = 0.34
@export_range(0.3, 0.8, 0.01) var tail_hitbox_end: float = 0.64
@export_range(8.0, 45.0, 1.0) var tail_damage: float = 20.0
@export_range(1.0, 8.0, 0.1) var tail_cooldown: float = 3.2

@export_group("Acid Vent Barrage & Coil Shield")
@export_range(0.5, 2.0, 0.05) var acid_vent_duration: float = 1.10
@export_range(2, 6, 1) var acid_vent_cloud_count: int = 4
@export_range(1.2, 3.5, 0.1) var acid_vent_radius: float = 2.1
@export_range(2.0, 10.0, 0.5) var acid_vent_tick_damage: float = 7.0
@export_range(2.0, 12.0, 0.2) var acid_vent_cooldown: float = 5.2
@export_range(0.8, 3.0, 0.1) var coil_shield_duration: float = 1.60
@export_range(0.2, 0.8, 0.05) var coil_shield_damage_multiplier: float = 0.45
@export_range(3.0, 14.0, 0.5) var coil_shield_cooldown: float = 7.5

@export_group("Phase 2 — Pipe Dive & Erupt Ambush")
@export_range(0.4, 1.8, 0.05) var pipe_dive_duration: float = 0.90
@export_range(0.4, 1.8, 0.05) var pipe_erupt_duration: float = 0.95
@export_range(0.1, 0.6, 0.01) var pipe_erupt_hitbox_start: float = 0.18
@export_range(0.2, 0.8, 0.01) var pipe_erupt_hitbox_end: float = 0.52
@export_range(12.0, 50.0, 1.0) var pipe_erupt_damage: float = 26.0
@export_range(3.0, 15.0, 0.5) var pipe_ambush_cooldown: float = 7.0

@export_group("Liberation Ending")
@export_range(1.0, 4.0, 0.1) var death_liberation_duration: float = 1.80
