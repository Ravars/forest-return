class_name EnemyAttackData
extends Resource
## Data-driven attack definition for balancing enemy telegraph, active, and recovery windows.
## Mirrors Forest Return's 3-phase animation-combat readability contract.

@export_group("Identity")
@export var attack_name: StringName = &"primary_attack"

@export_group("Damage & Knockback")
@export_range(1.0, 500.0, 1.0) var damage: float = 10.0
@export_range(0.0, 200.0, 1.0) var poise_damage: float = 10.0
@export_range(0.0, 30.0, 0.5) var knockback_force: float = 6.0
@export var hit_strength: HitData.HitStrength = HitData.HitStrength.LIGHT

@export_group("Range & Cooldown")
@export_range(0.5, 30.0, 0.1) var trigger_range: float = 3.2
@export_range(0.0, 15.0, 0.05) var cooldown: float = 1.1

@export_group("Animation-Driven Phases")
@export_range(0.05, 3.0, 0.01) var telegraph_duration: float = 0.40
## Seconds into telegraph when facing/tracking locks so the player can dodge cleanly.
@export_range(0.0, 3.0, 0.01) var tracking_lock_time: float = 0.25
@export_range(0.05, 3.0, 0.01) var active_duration: float = 0.35
## Active hitbox window inside the active phase (seconds from start of active phase).
@export_range(0.0, 3.0, 0.01) var hitbox_start_time: float = 0.08
@export_range(0.0, 3.0, 0.01) var hitbox_end_time: float = 0.22
@export_range(0.05, 3.0, 0.01) var recovery_duration: float = 0.30

@export_group("Lunge & Impulse")
@export_range(0.0, 30.0, 0.25) var lunge_speed: float = 9.5
@export_range(0.0, 20.0, 0.25) var lunge_vertical_impulse: float = 4.2


func build_hit_data(direction: Vector3, source: Node) -> HitData:
	return HitData.create(
		damage,
		hit_strength,
		knockback_force,
		direction,
		source,
		poise_damage,
		hit_strength == HitData.HitStrength.HEAVY
	)
