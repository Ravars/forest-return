class_name SprinklerSpireEnemy
extends EnemyBase
## N1 — The Sprinkler-Spire (Floor 1 — Rotating Bullet-Fan Turret).
## Stationary lawn-sprinkler turret that telegraphs 3 fire angles, spins firing
## 3 staggered spiraling lime droplet streams, then overheats for a 1.4s punish window.

signal droplet_fired(projectile: ToxicDropletProjectile)
signal overheat_started

const COLOR_LIME_TELEGRAPH := Color(0.682353, 0.909804, 0.117647, 0.75) # #AEE81E

static var _shared_line_mat: StandardMaterial3D = null

@export var turret_data: SprinklerSpireTurretData
@export var free_on_death: bool = false

@onready var ai: SprinklerSpireAIController = $SprinklerSpireAIController

var current_spin_angle: float = 0.0
var is_overheated: bool = false

var _telegraph_root: Node3D = null


func _on_enemy_ready() -> void:
	if turret_data == null:
		turret_data = SprinklerSpireTurretData.new()
	ai.setup(self)


func _exit_tree() -> void:
	clear_telegraph_lines()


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
	clear_telegraph_lines()
	var host := get_parent()
	if host == null:
		return
	if _shared_line_mat == null:
		_shared_line_mat = StandardMaterial3D.new()
		_shared_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared_line_mat.albedo_color = COLOR_LIME_TELEGRAPH

	_telegraph_root = Node3D.new()
	_telegraph_root.name = "SprinklerTelegraphLines"
	host.add_child(_telegraph_root)
	_telegraph_root.global_position = Vector3(global_position.x, 0.08, global_position.z)

	var count := maxi(turret_data.nozzle_count, 1)
	var line_len := 6.5
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.03, line_len)

	for i in range(count):
		var angle := base_angle + (TAU / float(count)) * float(i)
		var dir := Vector3(sin(angle), 0.0, cos(angle))
		var line := MeshInstance3D.new()
		line.mesh = box
		line.material_override = _shared_line_mat
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.position = dir * (line_len * 0.5 + 0.6)
		line.rotation.y = angle
		_telegraph_root.add_child(line)


func clear_telegraph_lines() -> void:
	if is_instance_valid(_telegraph_root):
		_telegraph_root.queue_free()
	_telegraph_root = null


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
	return fired
