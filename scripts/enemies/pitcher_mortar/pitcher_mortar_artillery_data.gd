class_name PitcherMortarArtilleryData
extends EnemyAttackData
## Balancing Resource for 10 — The Pitcher-Mortar's bio-artillery mortar shells,
## Triple-Lob Barrage, DigestiveAcidPool (Armor Melt), and Lid-Snap heavy stagger.

@export_group("Artillery Range & Timings")
@export_range(4.0, 30.0, 0.5) var artillery_max_range: float = 20.0
@export_range(0.3, 2.0, 0.05) var charge_windup_duration: float = 0.85
@export_range(0.1, 1.5, 0.05) var charge_tracking_lock_time: float = 0.55
@export_range(0.15, 1.0, 0.05) var fire_duration: float = 0.40
@export_range(0.2, 1.5, 0.05) var refill_duration: float = 0.65
@export_range(0.2, 1.5, 0.05) var lid_snap_stagger_duration: float = 0.55

@export_group("Triple-Lob Barrage")
@export_range(0.5, 2.5, 0.05) var barrage_duration: float = 1.25
@export_range(1, 5, 1) var barrage_shot_count: int = 3
@export_range(1.0, 5.0, 0.2) var barrage_spread_radius: float = 2.6
## Every Nth volley automatically upgrades to TripleLob_Barrage (or every shot if elite).
@export_range(1, 6, 1) var barrage_every_n_volleys: int = 3

@export_group("Acid Bomb & Armor-Melt Pool")
@export_range(0.3, 2.0, 0.05) var bomb_flight_time: float = 0.85
@export_range(2.0, 10.0, 0.2) var bomb_arc_height: float = 5.4
@export_range(4.0, 40.0, 1.0) var bomb_impact_damage: float = 16.0
@export_range(1.0, 5.0, 0.1) var pool_radius: float = 2.4
@export_range(2.0, 12.0, 0.25) var pool_duration: float = 5.5
@export_range(2.0, 20.0, 0.5) var pool_tick_damage: float = 7.0
@export_range(1.0, 2.0, 0.05) var armor_melt_multiplier: float = 1.35
