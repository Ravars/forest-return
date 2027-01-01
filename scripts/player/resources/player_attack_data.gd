class_name PlayerAttackData
extends Resource
## Data-driven attack definition for Player combo swings, dash-attacks,
## charged heavies, and specials.

@export_group("Identity")
@export var attack_name: StringName = &"combo1_cleave"
@export var animation_name: StringName = &"Combo1_Cleave"

@export_group("Damage & Impact")
@export_range(1.0, 500.0, 1.0) var damage: float = 18.0
@export_range(0.0, 200.0, 1.0) var poise_damage: float = 18.0
@export_range(0.0, 30.0, 0.5) var knockback_force: float = 6.5
@export var hit_strength: HitData.HitStrength = HitData.HitStrength.MID
@export var can_break_armor: bool = false
@export_range(0.0, 0.2, 0.005) var hit_stop_duration: float = 0.035

@export_group("Timing & Cancel Windows")
@export_range(0.1, 2.5, 0.01) var total_duration: float = 0.55
@export_range(0.0, 2.0, 0.01) var hitbox_start_time: float = 0.18
@export_range(0.0, 2.0, 0.01) var hitbox_end_time: float = 0.30
## Time after which a buffered light attack chains into the next combo hit.
@export_range(0.0, 2.5, 0.01) var combo_chain_window_start: float = 0.34
## Time after which Dash (Root-Step) can cancel the remaining recovery frames.
@export_range(0.0, 2.5, 0.01) var dash_cancel_window_start: float = 0.36

@export_group("Momentum & Armor")
@export_range(0.0, 25.0, 0.25) var forward_lunge_speed: float = 4.5
@export_range(1.0, 40.0, 0.5) var lunge_friction: float = 16.0
@export var has_super_armor: bool = false
@export var use_radial_hitbox: bool = false

@export_group("Reach")
## Width, height and length of the hit area, starting at the player. Zero keeps the form's own.
## A radial swing takes its width.
@export var hitbox_size: Vector3 = Vector3.ZERO
## How far ahead a slam comes down. Zero keeps the form's own.
@export var impact_distance: float = 0.0

@export_group("Multi-Hit")
## Swings above 1 re-strike the same targets, spaced `multi_hit_interval` apart.
@export_range(1, 8, 1) var hit_count: int = 1
@export_range(0.03, 0.6, 0.01) var multi_hit_interval: float = 0.1


func build_hit_data(direction: Vector3, source: Node, damage_scale: float = 1.0) -> HitData:
	var player := source as PlayerBase
	var data := HitData.create(
		damage * damage_scale * (player.damage_bonus() if player != null else 1.0),
		hit_strength,
		knockback_force * lerpf(1.0, 1.35, clampf(damage_scale - 1.0, 0.0, 1.0)),
		direction,
		source,
		poise_damage * damage_scale,
		can_break_armor or hit_strength == HitData.HitStrength.HEAVY
	)
	data.hit_stop_duration = hit_stop_duration
	data.attack = self
	return data
