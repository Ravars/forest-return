class_name SprinklerSpireEnemy
extends EnemyBase
## N1 — The Sprinkler-Spire (Floor 1 — Rotating Bullet-Fan Turret).
## Stationary lawn-sprinkler turret that telegraphs 3 fire angles, spins firing
## 3 staggered spiraling lime droplet streams, then overheats for a 1.4s punish window.

signal droplet_fired(projectile: ToxicDropletProjectile)
signal volley_fired
signal overheat_started

@export var turret_data: SprinklerSpireTurretData
@export var free_on_death: bool = false

@onready var ai: SprinklerSpireAIController = $SprinklerSpireAIController
@onready var vfx: SprinklerSpireVfx = $SprinklerSpireVfx

var current_spin_angle: float = 0.0
var is_overheated: bool = false


func _on_enemy_ready() -> void:
	if turret_data == null:
		turret_data = SprinklerSpireTurretData.new()
	ai.setup(self)
	vfx.setup(self)


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead:
		return
	# Exposed brass core during overheat takes bonus punish damage.
	if is_overheated and turret_data != null and turret_data.overheat_damage_multiplier > 1.0:
		var boosted := HitData.create(
			hit_data.damage * turret_data.overheat_damage_multiplier,
			hit_data.hit_strength,
			hit_data.knockback_force,
			hit_data.knockback_direction,
			hit_data.source,
			hit_data.poise_damage,
			hit_data.can_break_armor
		)
		super._on_hurtbox_hit_received(boosted)
		return
	super._on_hurtbox_hit_received(hit_data)


func show_telegraph_lines(base_angle: float) -> void:
	vfx.show_lanes(base_angle, turret_data.windup_duration)


func clear_telegraph_lines() -> void:
	vfx.hide_lanes()


func fire_nozzle_volley() -> Array[ToxicDropletProjectile]:
	var fired: Array[ToxicDropletProjectile] = []
	var host := get_parent()
	if host == null:
		return fired

	var count := maxi(turret_data.nozzle_count, 1)
	for i in range(count):
		var angle := current_spin_angle + (TAU / float(count)) * float(i)
		var dir := Vector3(sin(angle), 0.0, cos(angle)).normalized()
		var origin := global_position + Vector3(0.0, turret_data.nozzle_height, 0.0) + dir * turret_data.nozzle_radius
		var proj := ToxicDropletProjectile.spawn_droplet(
			host,
			origin,
			dir,
			turret_data.projectile_speed,
			turret_data.projectile_damage,
			turret_data.projectile_lifetime,
			self
		)
		fired.append(proj)
		droplet_fired.emit(proj)
	volley_fired.emit()
	return fired
