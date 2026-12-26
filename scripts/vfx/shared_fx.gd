class_name SharedFx
extends RefCounted
## Global one-shot VFX primitive factory shared across players, enemies, bosses, powers, and hazards.
## Every call spawns one self-freeing node under `host`. Uses CPU particles and
## screen-independent shaders only, so it runs on GL Compatibility / Android.

const _TEX := "res://assets/vfx/centipede/textures/"
const PUFF := preload(_TEX + "fx_puff.png")
const GLOW := preload(_TEX + "fx_glow.png")
const SPARK := preload(_TEX + "fx_spark.png")
const SHARD := preload(_TEX + "fx_shard.png")
const STAR := preload(_TEX + "fx_star.png")
const PETAL := preload(_TEX + "fx_petal.png")
const DROP := preload(_TEX + "fx_drop.png")
const BUBBLE := preload(_TEX + "fx_bubble.png")

const _SH := "res://assets/vfx/centipede/shaders/"
const TELEGRAPH_SHADER := preload(_SH + "fx_telegraph.gdshader")
const SHOCKWAVE_SHADER := preload(_SH + "fx_shockwave.gdshader")
const SLASH_SHADER := preload(_SH + "fx_slash.gdshader")
const PUDDLE_SHADER := preload(_SH + "fx_puddle.gdshader")
const SHIELD_SHADER := preload(_SH + "fx_shield.gdshader")
const LANE_SHADER := preload(_SH + "fx_lane.gdshader")
const COLUMN_SHADER := preload(_SH + "fx_column.gdshader")

static var _particle_materials: Dictionary = {}


## Shared billboard material per sprite; colour comes from the particles themselves.
static func particle_material(tex: Texture2D, additive: bool = false, along_velocity: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [tex.resource_path, additive, along_velocity]
	if _particle_materials.has(key):
		return _particle_materials[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = tex
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if not along_velocity:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
	_particle_materials[key] = mat
	return mat


static func make_particles(tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var streak := tex == SPARK
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 0.35, size * 1.7) if streak else Vector2(size, size)
	quad.material = particle_material(tex, streak or tex == GLOW, streak)
	p.mesh = quad
	p.particle_flag_align_y = streak
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.amount = maxi(amount, 1)
	p.lifetime = life
	p.explosiveness = 0.95
	p.lifetime_randomness = 0.35
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -gravity, 0.0)
	if not streak:
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -160.0
		p.angular_velocity_max = 160.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.15
	p.color = color
	var curve := Curve.new()
	if tex == PUFF or tex == GLOW:
		curve.add_point(Vector2(0.0, 0.35))
		curve.add_point(Vector2(0.3, 1.0))
		curve.add_point(Vector2(1.0, 0.0 if tex == GLOW else 0.15))
		p.damping_min = speed * 0.6
		p.damping_max = speed * 1.2
		p.angular_velocity_min = -35.0
		p.angular_velocity_max = 35.0
	else:
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(0.6, 0.85))
		curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	return p


static func burst(host: Node, at: Vector3, tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, dir: Vector3 = Vector3.UP, spread: float = 75.0) -> CPUParticles3D:
	var p := make_particles(tex, color, amount, speed, life, size, gravity)
	p.one_shot = true
	p.direction = dir
	p.spread = spread
	host.add_child(p)
	p.global_position = at
	p.emitting = true
	free_after(p, life * 1.4 + 0.1)
	return p


## Low ring of cartoon dust rolling outwards along the floor.
static func dust_ring(host: Node, at: Vector3, radius: float, color: Color, amount: int, speed: float, size: float = 0.8, life: float = 0.6) -> CPUParticles3D:
	var p := make_particles(PUFF, color, amount, speed, life, size, -0.6)
	p.one_shot = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.1
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.8
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	p.radial_accel_min = speed * 2.0
	p.radial_accel_max = speed * 3.2
	host.add_child(p)
	p.global_position = at
	p.emitting = true
	free_after(p, life * 1.4 + 0.1)
	return p


static func ground_quad(host: Node, at: Vector3, radius: float, shader: Shader) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = at
	return mi


static func shockwave(host: Node, at: Vector3, radius: float, color: Color, duration: float, width: float = 0.26) -> MeshInstance3D:
	var mi := ground_quad(host, at, radius, SHOCKWAVE_SHADER)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"width", width)
	animate(mi, &"t", 0.0, 1.0, duration, true)
	return mi


## Danger disc: the fill reaches the rim exactly when the hit lands.
static func telegraph(host: Node, at: Vector3, radius: float, duration: float, color: Color) -> MeshInstance3D:
	var mi := ground_quad(host, at, radius, TELEGRAPH_SHADER)
	(mi.material_override as ShaderMaterial).set_shader_parameter(&"color", color)
	animate(mi, &"progress", 0.0, 1.0, duration, false)
	return mi


## Danger lane following `points` on the floor (world space); the fill reaches the end after `duration`.
static func lane(host: Node, points: PackedVector3Array, width: float, duration: float, color: Color) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i].distance_to(points[i - 1])
	var origin := points[0]
	var travelled := 0.0
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(points.size()):
		if i > 0:
			travelled += points[i].distance_to(points[i - 1])
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := Vector3(-along.z, 0.0, along.x).normalized() * width * 0.5
		var u := travelled / maxf(length, 0.001)
		im.surface_set_uv(Vector2(u, 0.0))
		im.surface_add_vertex(points[i] - origin - side)
		im.surface_set_uv(Vector2(u, 1.0))
		im.surface_add_vertex(points[i] - origin + side)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := ShaderMaterial.new()
	mat.shader = LANE_SHADER
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"path_length", length)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_transform = Transform3D(Basis.IDENTITY, origin)
	animate(mi, &"progress", 0.0, 1.0, duration, false)
	free_after(mi, duration + 0.05)
	return mi


static func puddle(host: Node, at: Vector3, radius: float, life: float, color: Color, oil: Color, alpha: float = 1.0) -> MeshInstance3D:
	var mi := ground_quad(host, at + Vector3(0.0, 0.035, 0.0), radius, PUDDLE_SHADER)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"oil", oil)
	mat.set_shader_parameter(&"alpha", alpha)
	mat.set_shader_parameter(&"seed", fposmod(at.x * 3.7 + at.z * 1.9, 10.0))
	mat.set_shader_parameter(&"grow", 0.05)
	var tw := mi.create_tween()
	tween_param(tw, mat, &"grow", 0.05, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if life > 0.0:
		tw.tween_interval(maxf(life - 1.0, 0.0))
		tween_param(tw, mat, &"alpha", alpha, 0.0, 0.65)
		tw.tween_callback(mi.queue_free)
	return mi


## Open cone burst. `softness` 1.0 turns it into a lasting god-ray instead of a one-shot.
static func column(host: Node, at: Vector3, bottom: float, top: float, height: float, color: Color, softness: float = 0.0, duration: float = 0.4) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.bottom_radius = bottom
	cone.top_radius = top
	cone.height = height
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	cone.rings = 1
	mi.mesh = cone
	var mat := ShaderMaterial.new()
	mat.shader = COLUMN_SHADER
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"softness", softness)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = at + Vector3(0.0, height * 0.5, 0.0)
	if softness < 0.5:
		animate(mi, &"t", 0.0, 1.0, duration, true)
	return mi


## Horizontal crescent around `host_xform`'s origin, starting at `from_deg` (0 = its -Z forward).
static func slash(host: Node, xform: Transform3D, inner: float, outer: float, from_deg: float, sweep_deg: float, color: Color, duration: float, tilt: float = 0.0) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	var steps := maxi(int(absf(sweep_deg) / 8.0), 8)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(steps + 1):
		var f := float(i) / float(steps)
		var a := deg_to_rad(from_deg + sweep_deg * f)
		var dir := Vector3(sin(a), 0.0, -cos(a))
		im.surface_set_uv(Vector2(f, 0.0))
		im.surface_add_vertex(dir * inner)
		im.surface_set_uv(Vector2(f, 1.0))
		im.surface_add_vertex(dir * outer + Vector3(0.0, tilt * sin(f * PI), 0.0))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := ShaderMaterial.new()
	mat.shader = SLASH_SHADER
	mat.set_shader_parameter(&"color", color)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_transform = xform
	var tw := mi.create_tween()
	tween_param(tw, mat, &"head", 0.0, 1.0, duration)
	tween_param(tw.parallel(), mat, &"tail", 0.0, 1.0, duration).set_delay(duration * 0.55)
	tw.tween_callback(mi.queue_free)
	return mi


## Jagged two-colour electric arc between two points; lasts a few frames.
static func arc(host: Node, from: Vector3, to: Vector3, color: Color, thickness: float = 0.05, life: float = 0.09) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	var axis := to - from
	var side := axis.cross(Vector3(0.0, 0.73, 0.68)).normalized()
	var up := axis.cross(side).normalized()
	const STEPS := 7
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(STEPS + 1):
		var f := float(i) / float(STEPS)
		var amp := sin(f * PI) * axis.length() * 0.16
		var c := axis * f + (side * randf_range(-1.0, 1.0) + up * randf_range(-1.0, 1.0)) * amp
		var w := thickness * (0.25 + sin(f * PI))
		im.surface_add_vertex(c + side * w)
		im.surface_add_vertex(c - side * w)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = from
	free_after(mi, life)
	return mi


## Tweens a shader uniform through its setter; property paths fail on uniforms that were never set.
static func tween_param(tw: Tween, mat: ShaderMaterial, param: StringName, from: float, to: float, duration: float) -> MethodTweener:
	mat.set_shader_parameter(param, from)
	return tw.tween_method(func(v: float) -> void: mat.set_shader_parameter(param, v), from, to, duration)


static func animate(mi: MeshInstance3D, param: StringName, from: float, to: float, duration: float, free_at_end: bool) -> void:
	var tw := mi.create_tween()
	tween_param(tw, mi.material_override as ShaderMaterial, param, from, to, duration)
	if free_at_end:
		tw.tween_callback(mi.queue_free)


static func free_after(node: Node, delay: float) -> void:
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(node.queue_free)
