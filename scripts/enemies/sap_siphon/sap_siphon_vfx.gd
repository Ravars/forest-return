class_name SapSiphonVfx
extends Node3D
## Every visual effect of The Sap-Siphon; holds no gameplay. Listens to its tether signals, states and events.
## Mint is living sap, yellow and cyan are the broken tether. A plus always means "this heals".

const COLOR_SAP := Color("#2CF2B3")
const COLOR_TETHER := Color("#4DFFBE")
const COLOR_LIGHT := Color("#D9FFF5")
const COLOR_GLASS := Color("#DDF3EC")
const COLOR_BRASS := Color("#A68544")
const COLOR_VOLT := Color("#FFE14D")
const COLOR_CYAN := Color("#40C4FF")
const TETHER_SHADER := preload("res://assets/enemies/sap_siphon/vfx/fx_sap_tether.gdshader")
const ATTACH_TIME := 0.14
const WHIP_TIME := 0.42

static var _plus_mesh: ArrayMesh

var siphon: SapSiphonEnemy

var _strand: MeshInstance3D
var _strand_mat: ShaderMaterial
var _aura: Node3D
var _tip_glow: Sprite3D
var _fluid: StandardMaterial3D
var _orb: MeshInstance3D
var _jar: MeshInstance3D
var _ally: EnemyBase
var _is_live: bool = false
var _was_violent: bool = false
var _end_pending: bool = false
var _live_time: float = 0.0
var _ally_at: Vector3 = Vector3.ZERO
var _state: StringName = &""
var _state_time: float = 0.0
var _clock: float = 0.0
var _next_puff: float = 0.0
var _next_leak: float = 0.0


func setup(p_siphon: SapSiphonEnemy) -> void:
	siphon = p_siphon
	_orb = siphon.model_root.find_child("SapSiphon_EmitterOrb", true, false) as MeshInstance3D
	_jar = siphon.model_root.find_child("SapSiphon_GlassJar", true, false) as MeshInstance3D
	_own_fluid(siphon.model_root.find_child("SapSiphon_BioSapFluid", true, false) as MeshInstance3D)
	_build_spotlight()
	_strand = _make_strand(self)
	_strand.top_level = true
	_strand.visible = false
	_strand_mat = _strand.material_override as ShaderMaterial
	_tip_glow = Sprite3D.new()
	_tip_glow.texture = CentipedeFx.GLOW
	_tip_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tip_glow.modulate = COLOR_TETHER
	_tip_glow.top_level = true
	_tip_glow.visible = false
	add_child(_tip_glow)
	siphon.ally_tether_started.connect(_on_tether_started)
	siphon.ally_tether_ended.connect(_on_tether_ended)
	siphon.combat_vfx_event.connect(_on_vfx_event)
	siphon.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void:
		_state = to
		_state_time = 0.0
		_next_puff = _clock
	)


## Rising "+" signs, shared with the healing mist. Kept emitting until freed.
static func make_plus_particles(color: Color, amount: int, life: float, size: float, rise: float) -> CPUParticles3D:
	var p := CentipedeFx.make_particles(CentipedeFx.DROP, color, amount, rise, life, size, 0.0)
	p.mesh = _get_plus_mesh()
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size
	p.spread = 8.0
	p.angle_min = 0.0
	p.angle_max = 0.0
	p.angular_velocity_min = 0.0
	p.angular_velocity_max = 0.0
	p.explosiveness = 0.0
	return p


func _exit_tree() -> void:
	_is_live = false
	_end_pending = false
	if is_instance_valid(_aura):
		_aura.queue_free()
	_aura = null


func _process(delta: float) -> void:
	if siphon == null:
		return
	_clock += delta
	_state_time += delta
	if _end_pending:
		_end_pending = false
		_finish_tether()
	if _is_live:
		_live_time += delta
		if is_instance_valid(_ally):
			_ally_at = _chest_of(_ally)
		_place_strand(_strand, _tip(), _ally_at)
		_strand_mat.set_shader_parameter(&"reach", clampf(_live_time / ATTACH_TIME, 0.05, 1.0))
	_update_glow(delta)
	if _clock >= _next_puff:
		_puff()
	if siphon.is_glass_cracked and _state != &"Death" and _clock >= _next_leak:
		_leak()


func _update_glow(delta: float) -> void:
	var beat := 0.5 + 0.5 * sin(_clock * 10.7)
	var glow := 0.0
	var fluid := 0.45 if siphon.is_glass_cracked else 1.4
	match _state:
		&"Tether_Windup":
			var p := clampf(_state_time / siphon.tether_data.windup_duration, 0.0, 1.0)
			glow = 0.35 + p * 1.25 + 0.2 * beat * p
			fluid = 1.4 + p * 3.2
		&"Tether_ChannelLoop":
			glow = 0.85 + 0.35 * beat
			fluid = 1.6 + 1.2 * beat
		&"Tether_BreakStagger":
			fluid = 2.6 if fmod(_clock, 0.12) < 0.05 else 0.1
		&"Death":
			fluid = 0.0
	_tip_glow.visible = glow > 0.0
	_tip_glow.global_position = _tip()
	_tip_glow.pixel_size = glow / CentipedeFx.GLOW.get_width()
	if _fluid != null:
		_fluid.emission_energy_multiplier = lerpf(_fluid.emission_energy_multiplier, fluid, clampf(delta * 20.0, 0.0, 1.0))


func _puff() -> void:
	_next_puff = _clock + 0.6
	match _state:
		&"Idle_Hover":
			_drip(0.13)
		&"Move_Glide":
			_next_puff = _clock + 0.14
			_burst(_hull(), CentipedeFx.GLOW, Color(COLOR_TETHER, 0.7), 1, 0.5, 0.45, 0.32, 1.5, Vector3.DOWN)
		&"Move_Flee":
			_next_puff = _clock + 0.06
			var back := -siphon.movement.get_forward()
			_burst(_hull(), CentipedeFx.SPARK, COLOR_TETHER, 2, 5.5, 0.22, 0.24, 0.0, back, 16.0)
			_burst(_hull(), CentipedeFx.PUFF, Color(COLOR_SAP, 0.35), 1, 1.8, 0.4, 0.5, 0.0, back, 20.0)
		&"Tether_Windup":
			_next_puff = _clock + 0.09
			_gather()
		&"Tether_ChannelLoop":
			_next_puff = _clock + 0.35
			_drip(0.13)
		&"Tether_BreakStagger":
			_next_puff = _clock + 0.07
			var hull := _hull()
			for color: Color in [COLOR_VOLT, COLOR_CYAN]:
				var side := Vector3(randf_range(-1.0, 1.0), randf_range(-0.7, 0.5), randf_range(-1.0, 1.0)).normalized()
				CentipedeFx.arc(siphon.get_parent(), hull + side * 0.6, hull - side.rotated(Vector3.UP, 0.8) * 0.6, color, 0.04, 0.08)


## Motes sucked into the needle while it loads.
func _gather() -> void:
	var p := CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_TETHER, 5, 0.1, 0.3, 0.26, 0.0)
	p.one_shot = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 0.95
	p.radial_accel_min = -22.0
	p.radial_accel_max = -18.0
	p.damping_min = 0.0
	p.damping_max = 0.0
	siphon.get_parent().add_child(p)
	p.global_position = _tip()
	p.emitting = true
	CentipedeFx.free_after(p, 0.45)


func _drip(size: float) -> void:
	var tip := _tip()
	_burst(tip, CentipedeFx.DROP, COLOR_SAP, 1, 0.05, 0.35, size, 9.0, Vector3.DOWN, 5.0)
	CentipedeFx.shockwave(siphon.get_parent(), Vector3(tip.x, siphon.global_position.y + 0.07, tip.z), size * 3.0, COLOR_TETHER, 0.5, 0.2)


## The cracked jar never stops leaking.
func _leak() -> void:
	_next_leak = _clock + 0.16
	var hull := _hull() + Vector3(randf_range(-0.15, 0.15), -0.2, randf_range(-0.15, 0.15))
	_burst(hull, CentipedeFx.DROP, COLOR_SAP, 2, 1.0, 0.45, 0.17, 9.0)
	if randf() < 0.35:
		CentipedeFx.shockwave(siphon.get_parent(), Vector3(hull.x, siphon.global_position.y + 0.07, hull.z), 0.45, COLOR_SAP, 0.5, 0.2)


func _on_tether_started(ally: EnemyBase) -> void:
	if _end_pending:
		_end_pending = false
		_finish_tether()
	_ally = ally
	_ally_at = _chest_of(ally)
	_is_live = true
	_was_violent = false
	_live_time = 0.0
	_strand_mat.set_shader_parameter(&"radius", 0.055 if siphon.is_glass_cracked else 0.075)
	_place_strand(_strand, _tip(), _ally_at)
	_strand_mat.set_shader_parameter(&"reach", 0.05)
	_strand.visible = true
	_build_aura(ally)
	_star(_tip(), COLOR_LIGHT, 1.3)
	_burst(_tip(), CentipedeFx.DROP, COLOR_TETHER, 6, 3.6, 0.35, 0.16, 8.0, _ally_at - _tip(), 30.0)
	var landed := siphon.get_tree().create_timer(ATTACH_TIME, false)
	landed.timeout.connect(_on_tether_landed)


func _on_tether_landed() -> void:
	if not _is_live or not is_inside_tree():
		return
	_star(_ally_at, COLOR_LIGHT, 1.5)
	CentipedeFx.shockwave(siphon.get_parent(), Vector3(_ally_at.x, siphon.global_position.y + 0.08, _ally_at.z), 1.5, COLOR_TETHER, 0.35)


## The next state decides whether it snapped or just let go, so the look is picked one frame later.
func _on_tether_ended(_who: EnemyBase, broken_violently: bool) -> void:
	if not _is_live:
		return
	_was_violent = _was_violent or broken_violently
	_end_pending = true


func _finish_tether() -> void:
	_is_live = false
	_strand.visible = false
	_ally = null
	var snapped_off := _was_violent or _state in [&"Tether_BreakStagger", &"GlassCrack_Stagger", &"Death"]
	_drop_aura(snapped_off)
	var from := _tip()
	if not snapped_off:
		_throw_half(from, _ally_at, 1.0, 0.25, 0.0)
		return
	var middle := from.lerp(_ally_at, 0.5)
	_throw_half(from, _ally_at, 0.55, WHIP_TIME, 0.55)
	_throw_half(_ally_at, from, 0.45, WHIP_TIME * 0.8, 0.45)
	_star(middle, COLOR_VOLT, 1.8)
	_burst(middle, CentipedeFx.SPARK, COLOR_VOLT, 10, 6.5, 0.28, 0.18, 8.0)
	_burst(middle, CentipedeFx.DROP, COLOR_SAP, 14, 4.2, 0.55, 0.2, 11.0)
	_trauma(0.1)


## A loose piece of the strand that whips back to the end it still hangs from.
func _throw_half(from: Vector3, to: Vector3, start: float, time: float, whip: float) -> void:
	var host := siphon.get_parent()
	if host == null:
		return
	var half := _make_strand(host)
	_place_strand(half, from, to)
	var mat := half.material_override as ShaderMaterial
	mat.set_shader_parameter(&"loose", 1.0)
	mat.set_shader_parameter(&"radius", 0.13)
	mat.set_shader_parameter(&"whip", 0.0)
	var tw := half.create_tween()
	CentipedeFx.tween_param(tw, mat, &"reach", start, 0.04, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	CentipedeFx.tween_param(tw.parallel(), mat, &"whip", 0.05 * signf(whip), whip, time)
	tw.tween_callback(half.queue_free)


func _build_aura(ally: EnemyBase) -> void:
	_drop_aura(false)
	_aura = Node3D.new()
	_aura.name = "SapSiphonShieldAura"
	ally.add_child(_aura)
	_aura.global_position = _chest_of(ally)
	var size := _body_size(ally)
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 20
	sphere.rings = 10
	shell.mesh = sphere
	shell.scale = Vector3(size.x, size.y, size.x)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = CentipedeFx.SHIELD_SHADER
	mat.set_shader_parameter(&"color", COLOR_SAP)
	shell.material_override = mat
	_aura.add_child(shell)
	var tw := shell.create_tween()
	tw.tween_interval(ATTACH_TIME)
	CentipedeFx.tween_param(tw, mat, &"power", 0.0, 1.0, 0.25)
	var motes := make_plus_particles(COLOR_TETHER, 5, 1.0, 0.26, 1.1)
	motes.name = "Motes"
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = size.x * 0.8
	_aura.add_child(motes)
	motes.emitting = true


func _drop_aura(shattered: bool) -> void:
	if not is_instance_valid(_aura):
		_aura = null
		return
	var shell := _aura.get_node("Shell") as MeshInstance3D
	(_aura.get_node("Motes") as CPUParticles3D).emitting = false
	var mat := shell.material_override as ShaderMaterial
	var tw := _aura.create_tween()
	CentipedeFx.tween_param(tw, mat, &"shatter" if shattered else &"power", 0.0 if shattered else 1.0, 1.0 if shattered else 0.0, 0.3)
	tw.tween_callback(_aura.queue_free)
	_aura = null


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := siphon.get_parent()
	if host == null:
		return
	var hull := _hull()
	var ground := siphon.global_position + Vector3(0.0, 0.08, 0.0)
	match event_name:
		&"sap_siphon_tether_break":
			_star(hull, COLOR_VOLT, 1.6)
			_burst(hull, CentipedeFx.SPARK, COLOR_CYAN, 10, 6.5, 0.28, 0.2, 8.0)
			_burst(hull + Vector3(0.0, 0.4, 0.0), CentipedeFx.PUFF, Color(0.2, 0.24, 0.24, 0.6), 3, 1.2, 0.7, 0.5, -1.2)
		&"sap_siphon_glass_crack":
			_star(hull, Color.WHITE, 2.0)
			_burst(hull, CentipedeFx.SHARD, COLOR_GLASS, 12, 5.0, 0.55, 0.2, 12.0)
			_burst(hull, CentipedeFx.DROP, COLOR_SAP, 14, 3.8, 0.55, 0.2, 10.0)
			CentipedeFx.shockwave(host, ground, 1.3, COLOR_SAP, 0.35)
			_draw_cracks()
			_trauma(0.1)
		&"sap_siphon_hit_react":
			_burst(hull, CentipedeFx.DROP, COLOR_SAP, 6, 3.4, 0.4, 0.16, 10.0)
			_burst(hull, CentipedeFx.SPARK, COLOR_LIGHT, 5, 5.0, 0.2, 0.15, 6.0)
		&"sap_siphon_death_healing_mist":
			_star(hull, Color.WHITE, 2.6)
			_burst(hull, CentipedeFx.SHARD, COLOR_GLASS, 16, 6.0, 0.7, 0.24, 12.0)
			_burst(hull, CentipedeFx.SHARD, COLOR_BRASS, 6, 4.4, 0.8, 0.22, 12.0)
			_burst(hull, CentipedeFx.DROP, COLOR_SAP, 18, 5.4, 0.7, 0.24, 11.0)
			CentipedeFx.column(host, ground, 0.35, 1.1, 1.7, COLOR_TETHER, 0.0, 0.4)
			CentipedeFx.shockwave(host, ground, siphon.tether_data.healing_mist_radius, COLOR_TETHER, 0.45)
			_trauma(0.14)


## White lines on the jar that stay for the rest of its life.
func _draw_cracks() -> void:
	if _jar == null:
		return
	var im := ImmediateMesh.new()
	var box := _jar.get_aabb()
	var centre := box.get_center()
	var around := box.size.x * 0.5 + 0.012
	for k in 5:
		var angle := TAU * k / 5.0
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 5:
			angle += 0.22 if i % 2 == 0 else -0.12
			var y := centre.y + box.size.y * (0.32 - 0.16 * i)
			var wide := 0.05 * (1.0 - i / 4.6)
			for side: float in [-wide, wide]:
				im.surface_add_vertex(Vector3(centre.x + cos(angle + side * 3.0) * around, y, centre.z + sin(angle + side * 3.0) * around))
		im.surface_end()
	var lines := MeshInstance3D.new()
	lines.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color.WHITE
	lines.material_override = mat
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jar.add_child(lines)


## The scene's plain cone becomes a soft light shaft with a pool of light on the floor.
func _build_spotlight() -> void:
	var cone := siphon.floor_spotlight
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.16
	mesh.bottom_radius = 0.72
	mesh.height = 0.95
	mesh.radial_segments = 18
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	cone.mesh = mesh
	cone.position.y = 0.52
	var shaft := ShaderMaterial.new()
	shaft.shader = CentipedeFx.COLUMN_SHADER
	shaft.set_shader_parameter(&"color", COLOR_TETHER)
	shaft.set_shader_parameter(&"softness", 1.0)
	cone.material_override = shaft
	var pool := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.3
	quad.orientation = PlaneMesh.FACE_Y
	pool.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = CentipedeFx.GLOW
	mat.albedo_color = Color(COLOR_SAP, 0.55)
	pool.material_override = mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position.y = -0.46
	cone.add_child(pool)


func _make_strand(parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 8
	tube.rings = 36
	mi.mesh = tube
	var mat := ShaderMaterial.new()
	mat.shader = TETHER_SHADER
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 14.0
	parent.add_child(mi)
	return mi


## Y points at `to`, Z is up; the shader does the rest.
func _place_strand(strand: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var axis := to - from
	var span := maxf(axis.length(), 0.1)
	var dir := axis / span if axis.length() > 0.1 else Vector3.DOWN
	var ref := Vector3.FORWARD if absf(dir.y) > 0.95 else Vector3.UP
	var right := ref.cross(dir).normalized()
	strand.global_transform = Transform3D(Basis(right, dir, right.cross(dir)), from)
	var mat := strand.material_override as ShaderMaterial
	mat.set_shader_parameter(&"span", span)
	mat.set_shader_parameter(&"sag", clampf(span * 0.07, 0.1, 0.5))


func _tip() -> Vector3:
	if _orb == null or not _orb.is_inside_tree():
		return siphon.global_position + Vector3(0.0, 0.4, 0.0)
	return _orb.global_transform * _orb.get_aabb().get_center()


func _hull() -> Vector3:
	return siphon.global_position + Vector3(0.0, 1.1, 0.0)


func _chest_of(ally: EnemyBase) -> Vector3:
	if ally.body_collision != null:
		return ally.body_collision.global_position
	return ally.global_position + Vector3(0.0, 0.95, 0.0)


## Half width and half height of a shell around the ally.
func _body_size(ally: EnemyBase) -> Vector2:
	var size := Vector2(0.6, 0.9)
	var shape: Shape3D = ally.body_collision.shape if ally.body_collision != null else null
	if shape is CapsuleShape3D:
		size = Vector2((shape as CapsuleShape3D).radius, (shape as CapsuleShape3D).height * 0.5)
	elif shape is CylinderShape3D:
		size = Vector2((shape as CylinderShape3D).radius, (shape as CylinderShape3D).height * 0.5)
	elif shape is SphereShape3D:
		size = Vector2.ONE * (shape as SphereShape3D).radius
	elif shape is BoxShape3D:
		var box := (shape as BoxShape3D).size
		size = Vector2(maxf(box.x, box.z), box.y) * 0.5
	return size * 1.2 + Vector2(0.25, 0.15)


## Own copy of the sap material, so each drone glows by itself.
func _own_fluid(mi: MeshInstance3D) -> void:
	if mi == null or mi.mesh == null:
		return
	var mat := mi.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	_fluid = mat.duplicate() as StandardMaterial3D
	mi.set_surface_override_material(0, _fluid)


func _burst(at: Vector3, tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, dir: Vector3 = Vector3.UP, spread: float = 75.0) -> void:
	CentipedeFx.burst(siphon.get_parent(), at, tex, color, amount, speed, life, size, gravity, dir.normalized(), spread)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(siphon.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## A flat plus one unit wide with an ink edge; the particle colour tints it.
static func _get_plus_mesh() -> ArrayMesh:
	if _plus_mesh != null:
		return _plus_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		var grow := 0.0 if layer == 1 else 0.09
		st.set_color(Color.WHITE if layer == 1 else Color(0.05, 0.08, 0.07))
		for half: Vector2 in [Vector2(0.41, 0.14), Vector2(0.14, 0.41)]:
			var h := half + Vector2.ONE * grow
			var z := 0.02 * layer
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				st.add_vertex(Vector3(corner.x * h.x, corner.y * h.y, z))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	st.set_material(mat)
	_plus_mesh = st.commit()
	return _plus_mesh
