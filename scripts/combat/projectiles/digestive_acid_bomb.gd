class_name DigestiveAcidBomb
extends Node3D
## High-arcing glowing #D4FF33 bio-artillery shell launched by 10 — The Pitcher-Mortar.
## Bursts on landing for splash damage and spawns a sizzling crimson-rimmed DigestiveAcidPool.

signal impacted(impact_pos: Vector3, pool: DigestiveAcidPool)

const COLOR_ACID_GLOW := Color(0.831373, 1.0, 0.2, 1.0) # #D4FF33
const COLOR_CRIMSON := Color(0.721569, 0.137255, 0.203922, 0.9) # #B82334

var _start_pos: Vector3 = Vector3.ZERO
var _target_pos: Vector3 = Vector3.ZERO
var _flight_time: float = 0.85
var _arc_height: float = 5.4
var _impact_damage: float = 16.0
var _pool_tick_damage: float = 7.0
var _pool_radius: float = 2.4
var _pool_duration: float = 5.5
var _armor_melt_mult: float = 1.35
var _source_entity: Node = null

var _elapsed: float = 0.0
var _active: bool = false


static func launch_bomb(
	parent: Node,
	start_pos: Vector3,
	target_pos: Vector3,
	flight_time: float,
	arc_height: float,
	impact_damage: float,
	pool_tick_damage: float,
	pool_radius: float,
	pool_duration: float,
	armor_melt_mult: float,
	source_entity: Node
) -> DigestiveAcidBomb:
	var bomb := DigestiveAcidBomb.new()
	bomb.name = "DigestiveAcidBomb"
	bomb._start_pos = start_pos
	bomb._target_pos = Vector3(target_pos.x, 0.05, target_pos.z)
	bomb._flight_time = maxf(flight_time, 0.2)
	bomb._arc_height = maxf(arc_height, 1.5)
	bomb._impact_damage = impact_damage
	bomb._pool_tick_damage = pool_tick_damage
	bomb._pool_radius = pool_radius
	bomb._pool_duration = pool_duration
	bomb._armor_melt_mult = armor_melt_mult
	bomb._source_entity = source_entity
	bomb.position = start_pos
	parent.add_child(bomb)
	bomb.global_position = start_pos
	bomb._active = true
	return bomb


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR_ACID_GLOW
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = mat
	orb.mesh = sphere
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(orb)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	_elapsed += delta
	var t := clampf(_elapsed / _flight_time, 0.0, 1.0)
	var pos := _start_pos.lerp(_target_pos, t)
	pos.y += 4.0 * _arc_height * t * (1.0 - t)
	global_position = pos
	var squash := 1.0 + sin(t * PI * 4.0) * 0.14
	scale = Vector3(1.0 / squash, squash, 1.0 / squash)

	if t >= 1.0:
		_explode()


func _explode() -> void:
	if not _active:
		return
	_active = false
	var host := get_parent()

	if get_tree() != null:
		for node in get_tree().get_nodes_in_group(&"player"):
			if not (node is Node3D):
				continue
			var p := node as Node3D
			var diff := p.global_position - _target_pos
			if Vector2(diff.x, diff.z).length() <= _pool_radius:
				var hurtbox := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
				if hurtbox != null and not hurtbox.invulnerable:
					var dir := Vector3(diff.x, 0.0, diff.z)
					dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.BACK
					var hd := HitData.create(_impact_damage, HitData.HitStrength.MID, 6.0, dir, _source_entity)
					hurtbox.receive_hit(hd)

	var pool: DigestiveAcidPool = null
	if host != null:
		pool = DigestiveAcidPool.spawn_at(
			host,
			_target_pos,
			_pool_radius,
			_pool_duration,
			_pool_tick_damage,
			_armor_melt_mult,
			_source_entity
		)

	impacted.emit(_target_pos, pool)
	queue_free()
