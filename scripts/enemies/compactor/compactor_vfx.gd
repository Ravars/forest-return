class_name CompactorVfx
extends Node3D
## Every visual effect of The Compactor. Listens to its combat_vfx_event and state changes; holds no gameplay.
## Amber to crimson is danger for the player, gold is damage the player caused.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const CHOMP_SHADER := preload("res://assets/vfx/enemies/shaders/fx_chomp.gdshader")
const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_EMBER := Color("#FF6B2B")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_STEEL := Color("#8A7A6C")
const COLOR_OCHRE := Color("#B88635")
const COLOR_LEAF := Color("#6B7A3C")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)
const LANE_WIDTH := 0.95
const LANE_LENGTH := 3.7

var compactor: CompactorEnemy
var _lane_material: ShaderMaterial
var _trail: FloorRibbonTrail
var _glows: Dictionary = {}
var _discs: Array[MeshInstance3D] = []
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_compactor: CompactorEnemy) -> void:
	compactor = p_compactor
	# The scene's chevron node becomes a lane as long as the leap really is.
	_lane_material = ShaderMaterial.new()
	_lane_material.shader = LANE_SHADER
	_lane_material.set_shader_parameter(&"path_length", LANE_LENGTH)
	compactor.telegraph_chevron.mesh = _strip_mesh()
	compactor.telegraph_chevron.material_override = _lane_material
	compactor.telegraph_chevron.transform = Transform3D(Basis.from_scale(Vector3(LANE_WIDTH, 1.0, LANE_LENGTH)), Vector3(0.0, 0.08, 0.0))
	_trail = FloorRibbonTrail.new(9, 0.30)
	add_child(_trail)
	_collect_glows(compactor.model_root)
	compactor.combat_vfx_event.connect(_on_vfx_event)
	compactor.state_machine.state_changed.connect(_on_state_changed)


func set_lane_progress(progress: float) -> void:
	var f := clampf(progress, 0.0, 1.0)
	_lane_material.set_shader_parameter(&"progress", f)
	_lane_material.set_shader_parameter(&"color", COLOR_WARN.lerp(COLOR_HOT, f * f))


func get_mouth() -> Vector3:
	return compactor.global_transform * (Vector3(0.0, 0.42, -0.42) * compactor.model_root.scale.x)


func _process(delta: float) -> void:
	if compactor == null:
		return
	_clock += delta
	var glow := 1.0 + (0.5 if compactor.is_crammed else 0.0) * (1.0 + sin(_clock * 9.0))
	match _state:
		&"Attack_Telegraph", &"Scrap_Spit":
			glow = 2.4 + 0.8 * sin(_clock * 45.0)
		&"Attack_Recovery", &"Stagger_Knockback":
			glow = 0.25 if fmod(_clock, 0.22) < 0.13 else 1.0
		&"Scrap_Feast":
			glow = 1.8
		&"Death":
			glow = 0.0
	for mat: StandardMaterial3D in _glows.values():
		mat.emission_energy_multiplier = lerpf(mat.emission_energy_multiplier, glow, clampf(delta * 16.0, 0.0, 1.0))
	_trail.advance(compactor.global_position, _state == &"Attack_LeapBite", COLOR_EMBER)
	_update_timed_puffs()


func _update_timed_puffs() -> void:
	if _clock < _next_puff:
		return
	var host := compactor.get_parent()
	var back := compactor.global_transform.basis.z
	match _state:
		&"Move_Roll":
			_next_puff = _clock + 0.26
			CentipedeFx.burst(host, compactor.global_position + back * 0.3 + Vector3(0.0, 0.08, 0.0), CentipedeFx.PUFF, Color(COLOR_DUST, 0.4), 2, 0.8, 0.4, 0.26, -0.5)
			if compactor.is_crammed:
				CentipedeFx.burst(host, compactor.global_position + Vector3(0.0, 1.05, 0.0) + back * 0.2, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.0, 0.6, 0.34, -1.6)
		&"Stagger_Knockback":
			_next_puff = _clock + 0.05
			if compactor.velocity.length() > 2.5:
				CentipedeFx.burst(host, compactor.global_position + Vector3(0.0, 0.06, 0.0), CentipedeFx.SPARK, COLOR_GOLD, 4, 5.0, 0.22, 0.16, 8.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := compactor.get_parent()
	if host == null:
		return
	var center := compactor.global_position + Vector3(0.0, 0.42, 0.0)
	var ground := compactor.global_position + Vector3(0.0, 0.08, 0.0)
	var forward := compactor.movement.get_forward()
	match event_name:
		&"telegraph_start":
			set_lane_progress(0.0)
			CentipedeFx.burst(host, ground - forward * 0.2, CentipedeFx.PUFF, COLOR_DUST, 4, 1.5, 0.4, 0.4, -0.5, -forward, 50.0)
		&"tooth_flash":
			_star(get_mouth(), Color.WHITE, 1.15)
		&"leap_bite_launch":
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 6, 3.6, 0.5, 0.55, -0.6, (Vector3.UP * 0.4 - forward).normalized(), 28.0)
		&"jaw_clamp":
			_chomp(get_mouth() + forward * 0.35, 1.05, COLOR_EMBER)
			CentipedeFx.burst(host, get_mouth() + forward * 0.3, CentipedeFx.SPARK, COLOR_WARN, 8, 6.0, 0.2, 0.15, 6.0, forward, 60.0)
		&"bite_landed":
			_star(payload["position"], COLOR_HOT, 1.4)
			CentipedeFx.burst(host, payload["position"], CentipedeFx.SHARD, COLOR_LEAF, 7, 4.5, 0.5, 0.18, 12.0)
		&"jaws_stuck":
			CentipedeFx.burst(host, ground + forward * 0.45, CentipedeFx.SHARD, COLOR_STEEL, 8, 4.5, 0.5, 0.17, 14.0, Vector3.UP, 50.0)
			CentipedeFx.dust_ring(host, ground + forward * 0.45, 0.35, COLOR_DUST, 8, 1.6, 0.45, 0.45)
			CentipedeFx.shockwave(host, ground + forward * 0.45, 0.8, COLOR_GOLD, 0.26)
		&"hit_spark":
			var hit: HitData = payload.get("hit_data", null)
			var away := hit.knockback_direction if hit != null else -forward
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_WARN, 7, 6.5, 0.22, 0.16, 8.0, away + Vector3.UP * 0.3, 40.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_OCHRE, 3, 4.0, 0.45, 0.14, 14.0, away + Vector3.UP * 0.6, 40.0)
		&"stagger_scrape_sparks":
			_clear_discs()
			_star(center, COLOR_GOLD, 1.3)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_OCHRE, 6, 5.0, 0.5, 0.16, 14.0)
		&"bowl_impact":
			_star(payload["position"], COLOR_GOLD, 1.7)
			CentipedeFx.burst(host, payload["position"], CentipedeFx.SPARK, COLOR_GOLD, 12, 9.0, 0.28, 0.2, 7.0)
			_trauma(0.14)
		&"wall_slam":
			var normal: Vector3 = payload["normal"]
			_star(center - normal * 0.2, COLOR_GOLD, 1.9)
			CentipedeFx.burst(host, center - normal * 0.3, CentipedeFx.SHARD, COLOR_STEEL, 10, 6.0, 0.6, 0.18, 14.0, normal + Vector3.UP * 0.5, 50.0)
			CentipedeFx.burst(host, center - normal * 0.3, CentipedeFx.PUFF, COLOR_DUST, 5, 2.2, 0.5, 0.6, -0.4, normal, 60.0)
			_trauma(0.18)
		&"feast_chomp":
			var pile_at: Vector3 = payload["position"]
			_chomp(pile_at + Vector3(0.0, 0.55, 0.0), 0.75, COLOR_OCHRE)
			CentipedeFx.burst(host, pile_at + Vector3(0.0, 0.25, 0.0), CentipedeFx.SHARD, COLOR_STEEL, 6, 4.0, 0.45, 0.15, 13.0)
		&"crammed":
			CentipedeFx.shockwave(host, ground, 1.5, COLOR_HOT, 0.36)
			CentipedeFx.burst(host, center + Vector3(0.0, 0.4, 0.0), CentipedeFx.PUFF, COLOR_SMOKE, 5, 1.8, 0.7, 0.55, -1.4)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_HOT, 12, 6.0, 0.35, 0.18, 4.0)
		&"spit_telegraph":
			_clear_discs()
			var data := compactor.pack_data
			for target: Vector3 in payload["targets"]:
				_discs.append(CentipedeFx.telegraph(host, target + Vector3(0.0, 0.08, 0.0), data.spit_radius, data.spit_windup + data.spit_flight, COLOR_WARN))
			for disc in _discs:
				CentipedeFx.free_after(disc, data.spit_windup + data.spit_flight)
		&"spit_cancelled":
			_clear_discs()
		&"spit_fire":
			_discs.clear()
			var mouth := get_mouth()
			CentipedeFx.burst(host, mouth, CentipedeFx.PUFF, COLOR_SMOKE, 6, 3.0, 0.5, 0.55, -0.8, forward + Vector3.UP * 0.6, 35.0)
			CentipedeFx.burst(host, mouth, CentipedeFx.SPARK, COLOR_EMBER, 12, 8.0, 0.28, 0.18, 6.0, forward + Vector3.UP * 0.8, 35.0)
		&"crammed_burst":
			var radius := compactor.pack_data.burst_radius
			CentipedeFx.shockwave(host, ground, radius, COLOR_GOLD, 0.38, 0.32)
			_star(center, COLOR_GOLD, 2.6)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_OCHRE, 22, 9.0, 0.8, 0.24, 14.0)
			CentipedeFx.burst(host, center, CentipedeFx.PUFF, COLOR_SMOKE, 8, 3.2, 0.8, 0.95, -0.9)
			_trauma(0.28)
		&"scrap_death_burst":
			_clear_discs()
			CentipedeFx.burst(host, center, CentipedeFx.PUFF, COLOR_SMOKE, 5, 1.8, 0.7, 0.65, -1.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_STEEL, 10, 6.0, 0.7, 0.18, 14.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_WARN, 10, 7.5, 0.3, 0.18, 8.0)
			CentipedeFx.burst(host, center, CentipedeFx.PETAL, COLOR_LEAF, 6, 2.4, 1.2, 0.18, -0.2)


func _clear_discs() -> void:
	for disc in _discs:
		if is_instance_valid(disc):
			disc.queue_free()
	_discs.clear()


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(compactor.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _chomp(at: Vector3, size: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	mi.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = CHOMP_SHADER
	mat.set_shader_parameter(&"color", color)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compactor.get_parent().add_child(mi)
	mi.global_position = at
	CentipedeFx.animate(mi, &"t", 0.0, 1.0, 0.24, true)


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copies of the optic and furnace materials, so each Compactor lights up by itself.
func _collect_glows(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not (mat.resource_name.contains("AmberOptic") or mat.resource_name.contains("InnerGlow")):
				continue
			if not _glows.has(mat.resource_name):
				var own := mat.duplicate() as StandardMaterial3D
				own.emission_enabled = true
				own.emission = Color("#FF7A14") if mat.resource_name.contains("Amber") else Color("#FF3A0A")
				_glows[mat.resource_name] = own
			mi.set_surface_override_material(i, _glows[mat.resource_name])
	for child in node.get_children():
		_collect_glows(child)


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
