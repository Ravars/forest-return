class_name DigestiveAcidBomb
extends Node3D
## High-arcing glowing #D4FF33 bio-artillery shell launched by 10 — The Pitcher-Mortar.
## Bursts on landing for splash damage and spawns a sizzling crimson-rimmed DigestiveAcidPool.

signal impacted(impact_pos: Vector3, pool: DigestiveAcidPool)

const COLOR_ACID_GLOW := Color(0.831373, 1.0, 0.2, 1.0) # #D4FF33
const COLOR_DANGER := Color("#FF2A5F")
const COLOR_STEAM := Color(0.80, 0.92, 0.45, 0.5)
const COLOR_INK := Color("#141210")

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
var _marker: MeshInstance3D
var _shadow: MeshInstance3D
var _trail: CPUParticles3D
var _body: Node3D
## How full the landing marker already is at launch; the mortar's windup fills the first part.
var marker_start: float = 0.0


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
	_body = Node3D.new()
	add_child(_body)
	_add_ball(0.34, COLOR_INK, true)
	_add_ball(0.28, COLOR_ACID_GLOW, false)
	_add_ball(0.09, Color(1.0, 1.0, 0.85), false).position = Vector3(-0.1, 0.17, 0.17)
	var halo := Sprite3D.new()
	halo.texture = CentipedeFx.GLOW
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.modulate = Color(COLOR_ACID_GLOW, 0.55)
	halo.pixel_size = 1.5 / CentipedeFx.GLOW.get_width()
	add_child(halo)
	_trail = CentipedeFx.make_particles(CentipedeFx.DROP, COLOR_ACID_GLOW, 22, 1.0, 0.5, 0.24, 7.0)
	_trail.explosiveness = 0.0
	_trail.local_coords = false
	add_child(_trail)
	_trail.emitting = true
	_add_ground_marks.call_deferred()


func _exit_tree() -> void:
	for mark in [_marker, _shadow]:
		if is_instance_valid(mark):
			mark.queue_free()


func _add_ball(ball_radius: float, color: Color, inside_out: bool) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	if inside_out:
		mat.cull_mode = BaseMaterial3D.CULL_FRONT
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = ball_radius
	sphere.height = ball_radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = mat
	ball.mesh = sphere
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(ball)
	return ball


## Landing marker that is full on impact, and the bomb's own shadow running towards its middle.
func _add_ground_marks() -> void:
	var host := get_parent()
	if host == null or not _active:
		return
	_marker = CentipedeFx.ground_quad(host, _target_pos + Vector3(0.0, 0.04, 0.0), _pool_radius, CentipedeFx.TELEGRAPH_SHADER)
	var mat := _marker.material_override as ShaderMaterial
	mat.set_shader_parameter(&"color", COLOR_DANGER)
	mat.set_shader_parameter(&"core", Color(1.0, 0.96, 0.75))
	mat.set_shader_parameter(&"progress", marker_start)
	_shadow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	_shadow.mesh = quad
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = CentipedeFx.GLOW
	dark.albedo_color = Color(0.02, 0.018, 0.015, 0.85)
	dark.render_priority = 1
	_shadow.material_override = dark
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(_shadow)
	_update_look(clampf(_elapsed / _flight_time, 0.0, 1.0), Vector3.UP)


func _update_look(t: float, travelled: Vector3) -> void:
	# Stretched along its path, with a wet wobble.
	if travelled.length_squared() > 0.000001:
		var dir := travelled.normalized()
		var side := dir.cross(Vector3.RIGHT if absf(dir.y) > 0.95 else Vector3.UP).normalized()
		var long := 1.22 + sin(t * PI * 7.0) * 0.14
		_body.basis = Basis(side, dir, side.cross(dir)) * Basis.from_scale(Vector3(1.0 / sqrt(long), long, 1.0 / sqrt(long)))
	if is_instance_valid(_marker):
		(_marker.material_override as ShaderMaterial).set_shader_parameter(&"progress", lerpf(marker_start, 1.0, t))
	if is_instance_valid(_shadow):
		_shadow.global_position = Vector3(global_position.x, _target_pos.y + 0.06, global_position.z)
		_shadow.scale = Vector3.ONE * lerpf(1.7, 0.8, clampf(global_position.y / _arc_height, 0.0, 1.0))


## Crown of acid thrown up from the rim of the hit area.
func _play_splash(host: Node) -> void:
	var ground := _target_pos + Vector3(0.0, 0.06, 0.0)
	var glow := Color(COLOR_ACID_GLOW, 1.0)
	CentipedeFx.column(host, ground, _pool_radius * 0.45, _pool_radius * 0.95, 1.5, glow, 0.0, 0.38)
	CentipedeFx.column(host, ground, _pool_radius * 0.12, _pool_radius * 0.3, 2.4, glow, 0.0, 0.3)
	CentipedeFx.shockwave(host, ground + Vector3(0.0, 0.03, 0.0), _pool_radius * 1.08, glow, 0.32)
	CentipedeFx.burst(host, ground, CentipedeFx.DROP, glow, 18, 7.5, 0.7, 0.3, 14.0, Vector3.UP, 48.0)
	CentipedeFx.dust_ring(host, ground, _pool_radius * 0.6, COLOR_STEAM, 9, 2.4, 0.8, 0.6)
	var star := CentipedeFx.burst(host, ground + Vector3(0.0, 0.3, 0.0), CentipedeFx.STAR, Color(1.0, 1.0, 0.8), 1, 0.01, 0.16, 2.4, 0.0)
	star.scale_amount_min = 1.0
	# The last drops of the trail finish falling after the bomb is gone.
	_trail.reparent(host)
	_trail.emitting = false
	CentipedeFx.free_after(_trail, 0.8)
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", 0.12)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	_elapsed += delta
	var t := clampf(_elapsed / _flight_time, 0.0, 1.0)
	var pos := _start_pos.lerp(_target_pos, t)
	pos.y += 4.0 * _arc_height * t * (1.0 - t)
	var travelled := pos - global_position
	global_position = pos
	_update_look(t, travelled)

	if t >= 1.0:
		_explode()


func _explode() -> void:
	if not _active:
		return
	_active = false
	var host := get_parent()
	if host != null:
		_play_splash(host)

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
