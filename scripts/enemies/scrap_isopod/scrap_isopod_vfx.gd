class_name ScrapIsopodVfx
extends Node3D
## Every visual effect of the Scrap-Isopod. Listens to the enemy's combat_vfx_event and state changes;
## holds no gameplay. Danger is amber to crimson; gold means the player owns the ball.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const SPIN_SHADER := preload("res://assets/vfx/enemies/shaders/fx_scrap_spin.gdshader")
const COLOR_WARN := Color("#FF9E2C")
const COLOR_SEAM := Color("#FF6B2B")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_BLUR := Color("#D9CCF2")
const COLOR_CLANG := Color("#E6F0FF")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_DIZZY := Color("#FFE14D")
const COLOR_PLATE := Color("#8B7A92")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)
const CENTER := Vector3(0.0, 0.5, 0.0)
const LANE_WIDTH := 1.15
const DIZZY_STARS := 3

var isopod: ScrapIsopodEnemy
var _lanes: Array[MeshInstance3D] = []
var _spin: MeshInstance3D
var _core: MeshInstance3D
var _core_material: StandardMaterial3D
var _trail: FloorRibbonTrail
var _sparks: CPUParticles3D
var _dust: CPUParticles3D
var _stars: Node3D
var _telegraph: MeshInstance3D
var _seams: Array[StandardMaterial3D] = []
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_isopod: ScrapIsopodEnemy) -> void:
	isopod = p_isopod
	for i in range(2):
		_lanes.append(_add_mesh(_strip_mesh(), LANE_SHADER, true))
	var ball := SphereMesh.new()
	ball.radius = 0.62
	ball.height = 1.24
	ball.radial_segments = 24
	ball.rings = 12
	_spin = _add_mesh(ball, SPIN_SHADER, false)
	_spin.position = CENTER
	# Furnace core seen through the gaps between the locked plates.
	_core_material = StandardMaterial3D.new()
	_core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var core_ball := SphereMesh.new()
	core_ball.radius = 0.27
	core_ball.height = 0.54
	core_ball.radial_segments = 14
	core_ball.rings = 7
	core_ball.material = _core_material
	_core = MeshInstance3D.new()
	_core.mesh = core_ball
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.position = CENTER
	_core.visible = false
	add_child(_core)
	_trail = FloorRibbonTrail.new()
	add_child(_trail)
	_sparks = CentipedeFx.make_particles(CentipedeFx.SPARK, COLOR_SEAM, 26, 8.0, 0.32, 0.20, 14.0)
	_sparks.explosiveness = 0.0
	_sparks.local_coords = false
	_sparks.spread = 24.0
	_sparks.direction = Vector3(0.0, 0.55, 1.0)
	_sparks.position = Vector3(0.0, 0.08, 0.25)
	add_child(_sparks)
	_dust = CentipedeFx.make_particles(CentipedeFx.PUFF, COLOR_DUST, 14, 1.8, 0.55, 0.6, -0.8)
	_dust.explosiveness = 0.0
	_dust.local_coords = false
	_dust.direction = Vector3(0.0, 0.5, 1.0)
	_dust.spread = 40.0
	_dust.position = Vector3(0.0, 0.12, 0.3)
	add_child(_dust)
	_build_stars()
	_collect_seams(isopod.model_root)
	isopod.combat_vfx_event.connect(_on_vfx_event)
	isopod.state_machine.state_changed.connect(_on_state_changed)


## Danger lane for the next leg and, fainter, for the ricochet after it.
func show_route(from: Vector3, direction: Vector3, progress: float, show_ricochet: bool = true) -> void:
	var legs := ScrapIsopodRoute.trace(isopod, from, direction)
	for i in range(_lanes.size()):
		var lane := _lanes[i]
		lane.visible = i < legs.size() and (i == 0 or show_ricochet)
		if not lane.visible:
			continue
		var length: float = maxf(legs[i]["from"].distance_to(legs[i]["to"]), 0.1)
		var at: Vector3 = legs[i]["from"]
		lane.global_transform = Transform3D(Basis.looking_at(legs[i]["direction"]), Vector3(at.x, isopod.global_position.y + 0.08 + 0.005 * i, at.z))
		lane.scale = Vector3(LANE_WIDTH, 1.0, length)
		var mat := lane.material_override as ShaderMaterial
		mat.set_shader_parameter(&"path_length", length)
		mat.set_shader_parameter(&"color", COLOR_WARN.lerp(COLOR_HOT, clampf(progress * progress, 0.0, 1.0)))
		mat.set_shader_parameter(&"progress", clampf(progress * 2.0 - float(i), 0.0, 1.0) if show_ricochet else clampf(progress, 0.0, 1.0))
		mat.set_shader_parameter(&"alpha", 0.95 if i == 0 else 0.55)


func hide_route() -> void:
	for lane in _lanes:
		lane.visible = false


func _process(delta: float) -> void:
	if isopod == null:
		return
	_clock += delta
	var rolling := _state in [&"Roll_AttackLoop", &"Roll_Deflect", &"Roll_WallBounce"]
	var heat := isopod.get_heat()
	var hot := COLOR_GOLD if isopod.is_batted else COLOR_SEAM.lerp(COLOR_HOT, heat)
	if _spin.visible:
		var mat := _spin.material_override as ShaderMaterial
		mat.set_shader_parameter(&"streak", COLOR_GOLD if isopod.is_batted else COLOR_BLUR.lerp(COLOR_HOT, heat * 0.75))
		mat.set_shader_parameter(&"rim", hot)
		mat.set_shader_parameter(&"strength", 1.0 if rolling else 0.55)
		_spin.position.y = CENTER.y + isopod.model_root.position.y
	_sparks.color = hot
	var glow := 0.8
	if _state in [&"Curl_Enter", &"Slam_Windup", &"Roll_ChargeWindup"]:
		glow = 1.5 + 0.7 * sin(_clock * 38.0)
	elif rolling:
		glow = 1.4 + 0.8 * heat
	elif _state == &"Death":
		glow = 0.0
	elif _state in [&"Uncurl_DizzyLoop", &"Slam_Land"]:
		glow = 0.2 + (1.2 if fmod(_clock, 0.37) < 0.05 else 0.0)
	for seam in _seams:
		seam.emission_energy_multiplier = lerpf(seam.emission_energy_multiplier, glow, clampf(delta * 14.0, 0.0, 1.0))
	if _core.visible:
		_core.position.y = CENTER.y + isopod.model_root.position.y
		_core_material.albedo_color = hot.lerp(COLOR_WARN, 0.35 + 0.35 * sin(_clock * 38.0))
	if _stars.visible:
		_stars.rotation.y += delta * 4.2
	_update_timed_puffs()
	_trail.advance(isopod.global_position, rolling, hot)


func _update_timed_puffs() -> void:
	if _clock < _next_puff:
		return
	if _state == &"Move_Skitter":
		_next_puff = _clock + 0.24
		CentipedeFx.burst(isopod.get_parent(), isopod.global_position + isopod.global_transform.basis.z * 0.45 + Vector3(0.0, 0.08, 0.0), CentipedeFx.PUFF, Color(COLOR_DUST, 0.4), 2, 0.7, 0.4, 0.28, -0.5)
	elif _state == &"Uncurl_DizzyLoop":
		_next_puff = _clock + randf_range(0.10, 0.28)
		var a := _world(CENTER) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.1, 0.35), randf_range(-0.4, 0.4))
		CentipedeFx.arc(isopod.get_parent(), a, a + Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 0.5), randf_range(-0.5, 0.5)), COLOR_DIZZY, 0.035)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock
	if to not in [&"Curl_Enter", &"Roll_ChargeWindup", &"Roll_WallBounce"]:
		hide_route()
	_spin.visible = to in [&"Roll_ChargeWindup", &"Roll_AttackLoop", &"Roll_Deflect", &"Roll_WallBounce"]
	_core.visible = _spin.visible or to == &"Curl_Enter" or to == &"Slam_Windup"
	_sparks.emitting = to == &"Roll_AttackLoop" or to == &"Roll_ChargeWindup"
	_dust.emitting = _sparks.emitting
	_stars.visible = to == &"Uncurl_DizzyLoop"
	if to != &"Slam_Windup" and is_instance_valid(_telegraph):
		_telegraph.queue_free()
		_telegraph = null


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := isopod.get_parent()
	if host == null:
		return
	var center := _world(CENTER)
	var ground := isopod.global_position + Vector3(0.0, 0.08, 0.0)
	match event_name:
		&"curl_seam_flare":
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_SEAM, 10, 5.0, 0.28, 0.16, 6.0)
			CentipedeFx.dust_ring(host, ground, 0.5, COLOR_DUST, 8, 1.6, 0.45, 0.45)
		&"roll_rev_dust":
			# Plates locked: from here on light hits bounce off.
			_star(center + Vector3(0.0, 0.35, 0.0), COLOR_CLANG, 1.1)
			CentipedeFx.dust_ring(host, ground, 0.55, COLOR_DUST, 12, 3.0, 0.6, 0.5)
		&"roll_sparks_start":
			if isopod.current_bounce_count == 0 and not isopod.is_batted:
				var back := -isopod.active_roll_direction
				CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 9, 4.5, 0.6, 0.8, -0.6, (back + Vector3.UP * 0.4).normalized(), 28.0)
				CentipedeFx.shockwave(host, ground, 1.3, COLOR_SEAM, 0.26, 0.2)
				_trauma(0.10)
		&"roll_batted":
			var direction: Vector3 = payload["direction"]
			_star(center - direction * 0.5, Color.WHITE, 1.9)
			CentipedeFx.burst(host, center - direction * 0.4, CentipedeFx.SPARK, COLOR_GOLD, 18, 13.0, 0.3, 0.22, 4.0, direction, 34.0)
			_wall_ring(center - direction * 0.3, direction, 1.3, COLOR_GOLD)
			_trauma(0.22)
		&"roll_deflect_clang":
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_CLANG, 12, 9.0, 0.24, 0.18, 6.0)
			if _state != &"Roll_AttackLoop":
				_star(center, COLOR_CLANG, 1.2)
		&"batted_impact":
			var at: Vector3 = payload["position"]
			_star(at, COLOR_GOLD, 2.4)
			CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_PLATE, 12, 7.0, 0.6, 0.22, 14.0)
			CentipedeFx.shockwave(host, ground, 1.9, COLOR_GOLD, 0.32)
			_trauma(0.32)
		&"roll_wall_bounce":
			_wall_impact(payload)
		&"shell_crack_flip":
			_star(center, COLOR_DIZZY, 2.2)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_PLATE, 16, 7.5, 0.7, 0.24, 14.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_DIZZY, 16, 9.0, 0.32, 0.20, 8.0)
			CentipedeFx.shockwave(host, ground, 1.8, COLOR_DIZZY, 0.34)
			_trauma(0.30)
		&"uncurl_dizzy_sparks":
			CentipedeFx.burst(host, center, CentipedeFx.PUFF, Color(0.62, 0.60, 0.58, 0.7), 5, 1.4, 0.6, 0.55, -1.0)
		&"slam_telegraph":
			var disc_at: Vector3 = payload["position"]
			_telegraph = CentipedeFx.telegraph(host, disc_at + Vector3(0.0, 0.08, 0.0), isopod.roll_attack.slam_radius, payload["duration"], COLOR_WARN)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_SEAM, 10, 5.0, 0.28, 0.16, 6.0)
		&"slam_takeoff":
			CentipedeFx.dust_ring(host, ground, 0.5, COLOR_DUST, 10, 2.6, 0.6, 0.5)
		&"slam_impact":
			var radius := isopod.roll_attack.slam_radius
			CentipedeFx.shockwave(host, ground, radius, COLOR_SEAM, 0.38, 0.32)
			CentipedeFx.shockwave(host, ground + Vector3(0.0, 0.02, 0.0), radius * 0.6, COLOR_DIZZY, 0.24, 0.2)
			CentipedeFx.dust_ring(host, ground, 0.9, COLOR_DUST, 16, 4.0, 0.85, 0.6)
			CentipedeFx.burst(host, ground, CentipedeFx.SHARD, COLOR_SEAM, 14, 7.0, 0.55, 0.20, 16.0, Vector3.UP, 55.0)
			_trauma(0.30)
		&"scrap_isopod_death":
			CentipedeFx.burst(host, center, CentipedeFx.PUFF, COLOR_SMOKE, 7, 2.0, 0.9, 0.9, -1.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_PLATE, 16, 6.0, 0.8, 0.22, 14.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_SEAM, 14, 8.0, 0.35, 0.20, 8.0)
			CentipedeFx.shockwave(host, ground, 1.6, COLOR_SEAM, 0.32)
			CentipedeFx.puddle(host, isopod.global_position, 0.95, 3.5, Color("#1E1D1B"), Color("#4A3B47"), 0.85)


func _wall_impact(payload: Dictionary) -> void:
	var host := isopod.get_parent()
	var normal: Vector3 = payload["wall_normal"]
	var is_last: bool = payload["is_last"]
	var at := _world(CENTER) - normal * 0.42
	var size := 1.5 if is_last else 1.0 + 0.2 * isopod.current_bounce_count
	_star(at + normal * 0.25, COLOR_DIZZY, 1.7 * size)
	_wall_ring(at + normal * 0.05, normal, 1.2 * size, COLOR_HOT if is_last else COLOR_SEAM)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_SEAM, int(18 * size), 11.0, 0.34, 0.22, 9.0, normal, 62.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_PLATE, int(7 * size), 6.0, 0.6, 0.20, 15.0, (normal + Vector3.UP * 0.6).normalized(), 50.0)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, COLOR_DUST, 5, 2.4, 0.55, 0.75, -0.4, normal, 60.0)
	_trauma(0.34 if is_last else 0.20)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(isopod.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.20, size, 0.0)
	star.scale_amount_min = 1.0


## Shockwave standing upright, facing `normal`.
func _wall_ring(at: Vector3, normal: Vector3, radius: float, color: Color) -> void:
	var ring := CentipedeFx.shockwave(isopod.get_parent(), at, radius, color, 0.28, 0.24)
	var side := normal.cross(Vector3.UP).normalized()
	ring.global_transform.basis = Basis(side, normal, side.cross(normal))


func _world(local: Vector3) -> Vector3:
	return isopod.global_position + local + Vector3(0.0, isopod.model_root.position.y, 0.0)


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


func _build_stars() -> void:
	_stars = Node3D.new()
	_stars.position = Vector3(0.0, 1.15, 0.0)
	_stars.visible = false
	add_child(_stars)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = CentipedeFx.STAR
	mat.albedo_color = COLOR_DIZZY
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.34
	quad.material = mat
	for i in range(DIZZY_STARS):
		var star := MeshInstance3D.new()
		star.mesh = quad
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * float(i) / float(DIZZY_STARS)
		star.position = Vector3(cos(angle) * 0.5, 0.0, sin(angle) * 0.5)
		_stars.add_child(star)


## Own copy of the seam material, so each isopod heats up by itself.
func _collect_seams(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat != null and mat.resource_name.contains("SeamGlow"):
				if _seams.is_empty():
					var own := mat.duplicate() as StandardMaterial3D
					own.emission_enabled = true
					own.emission = Color("#FF4A12")
					own.albedo_color = Color("#7A2408")
					_seams.append(own)
				mi.set_surface_override_material(i, _seams[0])
	for child in node.get_children():
		_collect_seams(child)


func _add_mesh(mesh: Mesh, shader: Shader, in_world: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = in_world
	mi.visible = false
	add_child(mi)
	if in_world:
		mi.global_transform = Transform3D.IDENTITY
	return mi


## Unit strip from z 0 to -1; UV.x runs along it.
static func _strip_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = [Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, -1), Vector3(-0.5, 0, -1)]
	var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[i])
		st.add_vertex(corners[i])
	return st.commit()
