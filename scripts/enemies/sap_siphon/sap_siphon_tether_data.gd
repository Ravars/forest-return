class_name SapSiphonTetherData
extends Resource
## Balancing Resource for The Sap-Siphon's Bio-Mint ally tether, flee spacing,
## 50% HP glass-crack degradation, and death Healing Mist reward.

@export_group("Tether Range & Timing")
@export_range(2.0, 20.0, 0.25) var tether_range: float = 8.0
@export_range(3.0, 24.0, 0.25) var tether_break_range: float = 11.5
@export_range(0.1, 2.0, 0.05) var windup_duration: float = 0.50
@export_range(0.1, 2.0, 0.05) var break_stagger_duration: float = 0.50
@export_range(0.1, 2.0, 0.05) var glass_crack_stagger_duration: float = 0.45
@export_range(0.2, 8.0, 0.1) var tether_cooldown: float = 1.8

@export_group("Ally Buff Potency")
## Incoming damage multiplier applied to tethered ally (0.55 = 45% damage reduction).
@export_range(0.1, 1.0, 0.05) var ally_damage_multiplier: float = 0.55
## Weakened shield multiplier after the Sap-Siphon's bell-jar cracks at 50% HP.
@export_range(0.1, 1.0, 0.05) var cracked_ally_damage_multiplier: float = 0.75
@export_range(0.0, 20.0, 0.5) var ally_regen_per_sec: float = 3.5

@export_group("Evasive Fleeing")
@export_range(1.5, 10.0, 0.25) var flee_trigger_distance: float = 4.2
@export_range(3.0, 14.0, 0.25) var flee_safe_distance: float = 7.2
@export_range(1.0, 2.0, 0.05) var flee_speed_multiplier: float = 1.35
@export_range(0.5, 1.5, 0.05) var cracked_speed_multiplier: float = 0.85

@export_group("Death Healing Mist (Player Reward)")
@export_range(5.0, 100.0, 1.0) var healing_mist_amount: float = 20.0
@export_range(1.0, 6.0, 0.1) var healing_mist_radius: float = 2.6
@export_range(1.0, 15.0, 0.25) var healing_mist_duration: float = 5.5
