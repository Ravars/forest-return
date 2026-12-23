class_name WeedWackerVfx
extends Node3D
## Every visual effect of The Weed-Wacker. Listens to its combat_vfx_event and state changes; holds no gameplay.
## Amber to crimson is danger for the player, gold means the player owns the charge.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_SPARK := Color("#FFB347")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_COOLANT := Color("#4AC8D9")
const COLOR_ARC := Color("#40C4FF")
const COLOR_STEEL := Color("#A89B82")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)
const LANE_WIDTH := 1.35
const BLADE := Vector3(-0.42, 0.9, -0.45)

var ww: WeedWackerEnemy
var _lane_material: ShaderMaterial
var _trail: FloorRibbonTrail
var _teeth: StandardMaterial3D
var _eyes: StandardMaterial3D
var _disc: MeshInstance3D
var _state: StringName = &""
var _steered: bool = false
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_ww: WeedWackerEnemy) -> void:
	ww = p_ww
	_lane_material = ShaderMaterial.new()
	_lane_material.shader = LANE_SHADER
	ww.charge_rail_decal.mesh = CompactorVfx._strip_mesh()
	ww.charge_rail_decal.material_override = _lane_material
	ww.charge_rail_decal.top_level = true
	_trail = FloorRibbonTrail.new(16, 0.42)
	add_child(_trail)
	_collect_glows(ww.model_root)
	ww.combat_vfx_event.connect(_on_vfx_event)
	ww.state_machine.state_changed.connect(_on_state_changed)


## The danger lane, as long as the charge will really be.
func set_lane(direction: Vector3, progress: float) -> void:
	var length := maxf(ww.measure_charge(direction), 1.0)
	var f := clampf(progress, 0.0, 1.0)
	ww.charge_rail_decal.global_transform = Transform3D(Basis.looking_at(direction) * Basis.from_scale(Vector3(LANE_WIDTH, 1.0, length)), ww.global_position + Vector3(0.0, 0.08, 0.0))
	_lane_material.set_shader_parameter(&"path_length", length)
	_lane_material.set_shader_parameter(&"progress", f)
	_lane_material.set_shader_parameter(&"color", COLOR_WARN.lerp(COLOR_HOT, f * f))


func _process(delta: float) -> void:
	if ww == null:
		return
	_clock += delta
	var hot := COLOR_GOLD if _steered else COLOR_HOT
	var heat := 0.35
	match _state:
		&"Charge_Windup", &"Spin_Windup":
			heat = 2.4 + 0.8 * sin(_clock * 45.0)
		&"Charge_Run", &"Spin_Attack":
			heat = 3.0
		&"WallCrash_StunLoop", &"Saw_Wedged":
			heat = 1.6 if fmod(_clock, 0.31) < 0.06 else 0.1
		&"Death":
			heat = 0.0
	var angry := _state in [&"Charge_Windup", &"Spin_Windup", &"Charge_Run", &"Spin_Attack"]
	if _teeth != null:
		_teeth.emission = _teeth.emission.lerp(hot if angry else COLOR_WARN, clampf(delta * 12.0, 0.0, 1.0))
		_teeth.emission_energy_multiplier = lerpf(_teeth.emission_energy_multiplier, heat, clampf(delta * 16.0, 0.0, 1.0))
	if _eyes != null:
		_eyes.emission = _eyes.emission.lerp(hot if angry else COLOR_COOLANT, clampf(delta * 12.0, 0.0, 1.0))
		_eyes.emission_energy_multiplier = 0.0 if _state == &"Death" else maxf(heat, 1.0)
	_trail.advance(ww.global_position, _state == &"Charge_Run", COLOR_GOLD if _steered else COLOR_WARN)
	_update_timed_puffs()


func _update_timed_puffs() -> void:
	if _clock < _next_puff:
		return
	var host := ww.get_parent()
	var back := ww.global_transform.basis.z
	var blade := ww.to_global(BLADE)
	match _state:
		&"Charge_Windup", &"Spin_Windup":
			_next_puff = _clock + 0.07
			CentipedeFx.burst(host, blade, CentipedeFx.SPARK, COLOR_SPARK, 5, 7.0, 0.26, 0.17, 12.0, back + Vector3.UP * 0.8, 28.0)
			CentipedeFx.burst(host, ww.global_position + back * 0.35 + Vector3(0.0, 0.08, 0.0), CentipedeFx.PUFF, Color(COLOR_DUST, 0.45), 2, 2.2, 0.4, 0.38, -0.5, back + Vector3.UP * 0.3, 30.0)
		&"Charge_Run":
			_next_puff = _clock + 0.05
			CentipedeFx.burst(host, blade, CentipedeFx.SPARK, COLOR_GOLD if _steered else COLOR_SPARK, 5, 8.0, 0.28, 0.2, 10.0, back + Vector3.UP * 0.5, 35.0)
			CentipedeFx.burst(host, ww.global_position + Vector3(0.0, 0.08, 0.0), CentipedeFx.PUFF, Color(COLOR_DUST, 0.5), 2, 1.6, 0.5, 0.5, -0.6)
		&"WallCrash_StunLoop":
			_next_puff = _clock + 0.2
			var head := ww.global_position + Vector3(0.0, 1.45, 0.0)
			var a := randf() * TAU
			CentipedeFx.arc(host, head, head + Vector3(cos(a) * 0.5, randf_range(-0.2, 0.3), sin(a) * 0.5), COLOR_ARC)
			CentipedeFx.burst(host, head, CentipedeFx.DROP, COLOR_COOLANT, 2, 2.0, 0.5, 0.14, 12.0)
		&"Saw_Wedged":
			_next_puff = _clock + 0.09
			CentipedeFx.burst(host, blade - back * 0.25, CentipedeFx.SPARK, COLOR_SPARK, 4, 5.5, 0.24, 0.16, 10.0, back + Vector3.UP * 0.6, 50.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock
	if to != &"Charge_Run":
		_steered = false
	if to not in [&"Spin_Windup", &"Spin_Attack"]:
		_clear_disc()


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := ww.get_parent()
	if host == null:
		return
	var center := ww.global_position + Vector3(0.0, 0.85, 0.0)
	var ground := ww.global_position + Vector3(0.0, 0.08, 0.0)
	var forward := ww.movement.get_forward()
	match event_name:
		&"charge_heading_locked":
			_star(ww.to_global(BLADE), Color.WHITE, 1.4)
		&"charge_run_start":
			_steered = false
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 9, 4.2, 0.55, 0.7, -0.6, (Vector3.UP * 0.4 - forward).normalized(), 35.0)
			_trauma(0.1)
		&"charge_bent":
			var steered: bool = payload["steered"]
			_star(center, COLOR_GOLD if steered else Color.WHITE, 2.2 if steered else 1.2)
			if steered:
				_steered = true
				var direction: Vector3 = payload["direction"]
				var points := PackedVector3Array([ground, ground + direction * maxf(ww.measure_charge(direction), 1.0)])
				CentipedeFx.lane(host, points, LANE_WIDTH, 0.35, COLOR_GOLD)
				CentipedeFx.shockwave(host, ground, 1.6, COLOR_GOLD, 0.3)
				_trauma(0.16)
		&"mow_impact":
			_star(payload["position"], COLOR_GOLD if _steered else COLOR_WARN, 1.6)
			CentipedeFx.burst(host, payload["position"], CentipedeFx.SPARK, COLOR_GOLD if _steered else COLOR_SPARK, 10, 8.0, 0.28, 0.19, 8.0)
			CentipedeFx.burst(host, payload["position"], CentipedeFx.SHARD, COLOR_STEEL, 5, 5.0, 0.5, 0.17, 14.0)
		&"scrap_shredded":
			var at: Vector3 = payload["position"] + Vector3(0.0, 0.2, 0.0)
			CentipedeFx.burst(host, at, CentipedeFx.SHARD, Color("#B88635"), 14, 9.0, 0.6, 0.2, 13.0)
			CentipedeFx.shockwave(host, at, ww.charge_attack.shrapnel_radius, COLOR_GOLD, 0.26)
		&"charge_brake_sparks":
			CentipedeFx.burst(host, ground + forward * 0.3, CentipedeFx.SPARK, COLOR_SPARK, 8, 5.0, 0.3, 0.17, 9.0, forward + Vector3.UP * 0.4, 40.0)
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 5, 2.0, 0.5, 0.55, -0.5)
		&"wall_crash_impact":
			var into: Vector3 = payload["direction"]
			var front := center + into * 0.55
			var spray := Vector3.UP * 0.6 - into
			_star(front, COLOR_GOLD, 2.4)
			CentipedeFx.burst(host, front, CentipedeFx.SPARK, COLOR_SPARK, 18, 9.0, 0.35, 0.22, 9.0, spray, 60.0)
			CentipedeFx.burst(host, front, CentipedeFx.PUFF, COLOR_DUST, 7, 2.8, 0.6, 0.8, -0.5, spray, 70.0)
			if payload["wedged"]:
				CentipedeFx.burst(host, front, CentipedeFx.SHARD, COLOR_STEEL, 12, 6.5, 0.6, 0.2, 14.0, spray, 55.0)
			else:
				CentipedeFx.burst(host, ww.global_position + Vector3(0.0, 1.5, 0.0), CentipedeFx.DROP, COLOR_COOLANT, 14, 4.5, 0.7, 0.2, 13.0)
			_trauma(0.3)
		&"spin_telegraph":
			_clear_disc()
			_disc = CentipedeFx.telegraph(host, ground, payload["radius"], payload["duration"], COLOR_WARN)
		&"spin_broken":
			_star(center, COLOR_GOLD, 2.2)
			CentipedeFx.burst(host, ww.to_global(BLADE), CentipedeFx.SHARD, COLOR_STEEL, 10, 6.0, 0.6, 0.2, 14.0)
		&"spin_slash":
			_clear_disc()
			var radius: float = payload["radius"]
			CentipedeFx.slash(host, Transform3D(ww.global_transform.basis, center - Vector3(0.0, 0.1, 0.0)), radius * 0.45, radius, 0.0, 350.0, COLOR_HOT, 0.3)
			CentipedeFx.dust_ring(host, ground, radius * 0.6, COLOR_DUST, 12, 3.2)
			_trauma(0.18)
		&"weed_wacker_death":
			CentipedeFx.burst(host, center, CentipedeFx.PUFF, COLOR_SMOKE, 9, 2.4, 0.9, 0.95, -1.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_STEEL, 14, 7.0, 0.8, 0.22, 14.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_SPARK, 14, 8.5, 0.35, 0.2, 8.0)
			CentipedeFx.burst(host, center + Vector3(0.0, 0.6, 0.0), CentipedeFx.DROP, COLOR_COOLANT, 12, 4.0, 0.7, 0.2, 12.0)


func _clear_disc() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = null


func _exit_tree() -> void:
	_clear_disc()


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(ww.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copies of the hot teeth and eye materials, so each Weed-Wacker lights up by itself.
func _collect_glows(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.contains("HotTeeth"):
				if _teeth == null:
					_teeth = _own_glow(mat, COLOR_WARN)
				mi.set_surface_override_material(i, _teeth)
			elif mat.resource_name.contains("EyeCyan"):
				if _eyes == null:
					_eyes = _own_glow(mat, COLOR_COOLANT)
				mi.set_surface_override_material(i, _eyes)
	for child in node.get_children():
		_collect_glows(child)


func _own_glow(mat: StandardMaterial3D, color: Color) -> StandardMaterial3D:
	var own := mat.duplicate() as StandardMaterial3D
	own.emission_enabled = true
	own.emission = color
	return own
