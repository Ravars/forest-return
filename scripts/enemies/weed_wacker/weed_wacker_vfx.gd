class_name WeedWackerVfx
extends Node3D
## Every visual effect of The Weed-Wacker. Listens to its combat_vfx_event and state changes; holds no gameplay.
## Amber to crimson is danger for the player, gold means the player owns the charge.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const BLUR_SHADER := preload("res://assets/enemies/weed_wacker/fx_saw_blur.gdshader")
const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_FLAME := Color("#FF6A1A")
const COLOR_SPARK := Color("#FFB347")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_COOLANT := Color("#4AC8D9")
const COLOR_GLASS := Color("#D8F6FA")
const COLOR_ARC := Color("#40C4FF")
const COLOR_DIZZY := Color("#FFE14D")
const COLOR_STEEL := Color("#A89B82")
const COLOR_PAINT := Color("#6F8450")
const COLOR_RUST := Color("#A9501F")
const COLOR_GRASS := Color("#7FB03C")
const COLOR_FLOOR := Color("#6A655B")
const COLOR_STEAM := Color(0.80, 0.90, 0.92, 0.55)
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_EXHAUST := Color(0.34, 0.33, 0.31, 0.8)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)
const LANE_WIDTH := 1.35
## Half the width of the blur square; the cutting line reaches its edge.
const BLUR_REACH := 0.62
const FURROW_STEP := 0.2
## Moments of the Death clip: the blade buries itself, the body hits the floor.
const DEATH_BLADE_LANDS := 0.53
const DEATH_SLAM := 0.69

var ww: WeedWackerEnemy
var _lane_material: ShaderMaterial
var _trail: FloorRibbonTrail
var _teeth: StandardMaterial3D
var _eyes: StandardMaterial3D
var _disc: MeshInstance3D
var _skeleton: Skeleton3D
var _bones: Dictionary[StringName, int] = {}
var _blur: MeshInstance3D
var _blur_material: ShaderMaterial
var _blur_strength: float = 0.0
var _stars: Array[MeshInstance3D] = []
var _furrow: MeshInstance3D
var _furrow_points := PackedVector3Array()
var _state: StringName = &""
var _state_time: float = 0.0
var _steered: bool = false
var _clock: float = 0.0
var _next_puff: float = 0.0
var _next_smoke: float = 0.0
var _tick: int = 0
var _death_step: int = 0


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
	_find_bones()
	_build_blur()
	_build_stars()
	ww.combat_vfx_event.connect(_on_vfx_event)
	ww.state_machine.state_changed.connect(_on_state_changed)
	ww.hurtbox.hit_received.connect(_on_hit_received)


## The danger lane, as long as the charge will really be.
func set_lane(direction: Vector3, progress: float) -> void:
	var length := maxf(ww.measure_charge(direction), 1.0)
	var f := clampf(progress, 0.0, 1.0)
	ww.charge_rail_decal.global_transform = Transform3D(Basis.looking_at(direction) * Basis.from_scale(Vector3(LANE_WIDTH, 1.0, length)), ww.global_position + Vector3(0.0, 0.08, 0.0))
	_lane_material.set_shader_parameter(&"path_length", length)
	_lane_material.set_shader_parameter(&"progress", f)
	_lane_material.set_shader_parameter(&"color", COLOR_WARN.lerp(COLOR_HOT, f * f))


## World position of a model bone, or chest height when the model has no such bone.
func bone_position(bone: StringName) -> Vector3:
	return _bone_transform(bone).origin


func _process(delta: float) -> void:
	if ww == null:
		return
	_clock += delta
	_state_time += delta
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
	_update_blur(delta)
	_update_stars()
	if _state == &"Charge_Run":
		_extend_furrow()
	_update_smoke()
	_update_timed_puffs()
	if _state == &"Death":
		_update_death()


## The blur sits on the blade, in the blade's own plane.
func _update_blur(delta: float) -> void:
	var goal := 0.0
	match _state:
		&"Charge_Windup", &"Spin_Windup":
			goal = clampf(_state_time * 1.7, 0.0, 1.0)
		&"Charge_Run", &"Spin_Attack":
			goal = 1.0
	_blur_strength = move_toward(_blur_strength, goal, delta * (12.0 if goal > 0.0 else 3.5))
	_blur.visible = _blur_strength > 0.02 and _state != &"Death"
	if not _blur.visible:
		return
	var blade := _bone_transform(&"Saw_Blade")
	var normal := blade.basis.y.normalized()
	var side := normal.cross(Vector3.FORWARD if absf(normal.z) < 0.9 else Vector3.RIGHT).normalized()
	_blur.global_transform = Transform3D(Basis(side, normal, side.cross(normal)), blade.origin + normal * 0.03)
	_blur_material.set_shader_parameter(&"strength", _blur_strength)
	var angry := COLOR_WARN.lerp(COLOR_HOT, 0.35 if _state == &"Charge_Windup" else 0.15)
	_blur_material.set_shader_parameter(&"color", COLOR_GOLD if _steered else angry)


## Three stars circle the head while it is dizzy.
func _update_stars() -> void:
	var dizzy := _state == &"WallCrash_StunLoop"
	var head := bone_position(&"Coolant_Jug") + Vector3(0.0, 0.16, 0.0) if dizzy else Vector3.ZERO
	for i in range(_stars.size()):
		_stars[i].visible = dizzy
		if dizzy:
			var a := _clock * 5.0 + TAU * float(i) / float(_stars.size())
			_stars[i].global_position = head + Vector3(cos(a) * 0.46, 0.05 * sin(a * 2.0), sin(a) * 0.46)
			_stars[i].scale = Vector3.ONE * minf(_state_time * 5.0, 1.0) * (0.85 + 0.25 * sin(a))


## The exhaust stack: lazy puffs at rest, black smoke and flame when it revs.
func _update_smoke() -> void:
	if _clock < _next_smoke:
		return
	var host := ww.get_parent()
	var mouth := bone_position(&"Stack_Flap")
	var back := ww.global_transform.basis.z
	match _state:
		&"Idle":
			_next_smoke = _clock + 0.32
			CentipedeFx.burst(host, mouth, CentipedeFx.PUFF, COLOR_EXHAUST, 1, 0.9, 0.9, 0.44, -1.0, Vector3.UP, 15.0)
		&"Move_Walk", &"WallCrash_Recover", &"Charge_Brake":
			_next_smoke = _clock + 0.22
			CentipedeFx.burst(host, mouth, CentipedeFx.PUFF, COLOR_EXHAUST, 1, 1.4, 0.7, 0.46, -1.0, Vector3.UP + back * 0.4, 15.0)
		&"Charge_Windup", &"Spin_Windup":
			_next_smoke = _clock + 0.10
			CentipedeFx.burst(host, mouth, CentipedeFx.PUFF, COLOR_SMOKE, 1, 3.0, 0.55, 0.42, -1.5, Vector3.UP, 12.0)
			CentipedeFx.burst(host, mouth, CentipedeFx.PUFF, COLOR_FLAME, 1, 2.4, 0.16, 0.26 + _state_time * 0.22, 0.0, Vector3.UP, 8.0)
		&"Charge_Run", &"Spin_Attack":
			_next_smoke = _clock + 0.07
			CentipedeFx.burst(host, mouth, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.6, 0.6, 0.50, -1.2, Vector3.UP + back, 15.0)
		&"WallCrash_StunLoop", &"Saw_Wedged":
			_next_smoke = _clock + 0.20
			CentipedeFx.burst(host, bone_position(&"Engine") + Vector3(0.0, 0.25, 0.0), CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.3, 0.9, 0.46, -1.3, Vector3.UP, 25.0)


func _update_timed_puffs() -> void:
	if _clock < _next_puff:
		return
	_tick += 1
	var host := ww.get_parent()
	var back := ww.global_transform.basis.z
	var blade := bone_position(&"Saw_Blade")
	var floor_at := Vector3(blade.x, ww.global_position.y + 0.07, blade.z)
	match _state:
		&"Charge_Windup", &"Spin_Windup":
			_next_puff = _clock + 0.07
			var rise := Vector3.UP * (0.9 + _state_time) + back * 0.6
			CentipedeFx.burst(host, blade, CentipedeFx.SPARK, COLOR_SPARK, 7, 6.0 + _state_time * 4.0, 0.28, 0.34, 12.0, rise, 30.0)
			if _tick % 2 == 0:
				var foot := bone_position(&"Foot_L") + Vector3(0.0, -0.05, 0.0)
				CentipedeFx.burst(host, foot, CentipedeFx.PUFF, Color(COLOR_DUST, 0.5), 2, 2.4, 0.4, 0.38, -0.5, back + Vector3.UP * 0.3, 30.0)
		&"Charge_Run":
			_next_puff = _clock + 0.05
			CentipedeFx.burst(host, blade, CentipedeFx.SPARK, COLOR_GOLD if _steered else COLOR_SPARK, 7, 9.0, 0.28, 0.38, 10.0, back + Vector3.UP * 0.5, 38.0)
			if _tick % 2 == 0:
				CentipedeFx.burst(host, floor_at, CentipedeFx.SHARD, COLOR_FLOOR, 3, 5.5, 0.5, 0.17, 15.0, Vector3.UP + back * 0.6, 45.0)
				CentipedeFx.burst(host, ww.global_position + back * 0.3 + Vector3(0.0, 0.08, 0.0), CentipedeFx.PUFF, Color(COLOR_DUST, 0.5), 2, 1.8, 0.5, 0.52, -0.6)
			else:
				CentipedeFx.burst(host, floor_at, CentipedeFx.PETAL, COLOR_GRASS, 4, 4.6, 0.65, 0.17, 7.0, Vector3.UP + back * 0.5, 55.0)
		&"Charge_Brake":
			_next_puff = _clock + 0.07
			if _state_time < 0.28:
				var foot := bone_position(&"Foot_L" if _tick % 2 == 0 else &"Foot_R")
				CentipedeFx.burst(host, Vector3(foot.x, floor_at.y, foot.z), CentipedeFx.SPARK, COLOR_SPARK, 5, 5.0, 0.24, 0.30, 9.0, Vector3.UP * 0.5 - back, 35.0)
				CentipedeFx.burst(host, Vector3(foot.x, floor_at.y, foot.z), CentipedeFx.PUFF, Color(COLOR_DUST, 0.6), 2, 1.8, 0.45, 0.48, -0.5, Vector3.UP * 0.4 - back, 40.0)
		&"WallCrash_StunLoop":
			_next_puff = _clock + 0.18
			var jug := bone_position(&"Coolant_Jug") + Vector3(0.0, 0.12, 0.0)
			var from := jug if _tick % 2 == 0 else bone_position(&"Engine")
			var a := randf() * TAU
			CentipedeFx.arc(host, from, from + Vector3(cos(a) * 0.5, randf_range(-0.2, 0.3), sin(a) * 0.5), COLOR_ARC if _tick % 3 != 0 else COLOR_DIZZY)
			CentipedeFx.burst(host, jug, CentipedeFx.DROP, COLOR_COOLANT, 2, 2.0, 0.5, 0.15, 12.0)
			if _tick % 3 == 0:
				CentipedeFx.burst(host, jug, CentipedeFx.PUFF, COLOR_STEAM, 1, 1.4, 0.6, 0.34, -1.4, Vector3.UP, 30.0)
		&"Saw_Wedged":
			_next_puff = _clock + 0.08
			CentipedeFx.burst(host, blade - back * 0.25, CentipedeFx.SPARK, COLOR_SPARK, 6, 6.0, 0.26, 0.34, 10.0, back + Vector3.UP * 0.7, 50.0)
			if _tick % 5 == 0:
				CentipedeFx.burst(host, blade - back * 0.25, CentipedeFx.SHARD, COLOR_STEEL, 3, 4.5, 0.5, 0.15, 14.0, back + Vector3.UP, 40.0)


## Torn floor behind the charge: one jagged dark strip that grows with it and fades later.
func _extend_furrow() -> void:
	var at := ww.global_position + Vector3(0.0, 0.045, 0.0)
	if not is_instance_valid(_furrow):
		_furrow = MeshInstance3D.new()
		_furrow.mesh = ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.055, 0.048, 0.04, 0.5)
		_furrow.material_override = mat
		_furrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_furrow_points.clear()
		ww.get_parent().add_child(_furrow)
		_furrow.global_transform = Transform3D.IDENTITY
	if not _furrow_points.is_empty() and _furrow_points[_furrow_points.size() - 1].distance_to(at) < FURROW_STEP:
		return
	_furrow_points.append(at)
	var count := _furrow_points.size()
	if count < 2:
		return
	var im := _furrow.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(count):
		var along := _furrow_points[mini(i + 1, count - 1)] - _furrow_points[maxi(i - 1, 0)]
		var side := Vector3(-along.z, 0.0, along.x).normalized()
		# Same teeth every rebuild: they come from the index, not from chance.
		var left := 0.05 + (0.17 if i % 2 == 0 else 0.0) * absf(sin(float(i) * 2.3))
		var right := 0.05 + (0.17 if i % 3 == 0 else 0.02) * absf(sin(float(i) * 3.7 + 1.0))
		if i == 0:
			left = 0.0
			right = 0.0
		im.surface_add_vertex(_furrow_points[i] - side * left)
		im.surface_add_vertex(_furrow_points[i] + side * right)
	im.surface_end()


func _release_furrow() -> void:
	if is_instance_valid(_furrow):
		var tw := _furrow.create_tween()
		tw.tween_interval(0.9)
		tw.tween_property(_furrow.material_override, ^"albedo_color:a", 0.0, 0.8)
		tw.tween_callback(_furrow.queue_free)
	_furrow = null


## The blade flies off sparking, buries itself, then the body comes down and the engine blows.
func _update_death() -> void:
	var host := ww.get_parent()
	var blade := bone_position(&"Saw_Blade")
	if _state_time < DEATH_BLADE_LANDS and _state_time > 0.08 and _clock >= _next_puff:
		_next_puff = _clock + 0.04
		CentipedeFx.burst(host, blade, CentipedeFx.SPARK, COLOR_SPARK, 3, 3.5, 0.26, 0.30, 8.0)
	if _death_step == 0 and _state_time >= DEATH_BLADE_LANDS:
		_death_step = 1
		var at := Vector3(blade.x, ww.global_position.y + 0.08, blade.z)
		CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_GOLD, 10, 7.0, 0.3, 0.34, 9.0, Vector3.UP, 55.0)
		CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_FLOOR, 6, 4.5, 0.5, 0.17, 14.0, Vector3.UP, 45.0)
		CentipedeFx.dust_ring(host, at, 0.2, COLOR_DUST, 6, 1.2, 0.4, 0.4)
	elif _death_step == 1 and _state_time >= DEATH_SLAM:
		_death_step = 2
		var engine := bone_position(&"Engine")
		var ground := Vector3(engine.x, ww.global_position.y + 0.08, engine.z)
		var jug := bone_position(&"Coolant_Jug")
		_star(engine, COLOR_WARN, 2.0)
		CentipedeFx.burst(host, engine, CentipedeFx.PUFF, COLOR_FLAME, 7, 3.6, 0.32, 0.80, -1.0)
		CentipedeFx.burst(host, engine, CentipedeFx.PUFF, COLOR_GOLD, 4, 2.0, 0.22, 0.55, 0.0)
		CentipedeFx.burst(host, engine, CentipedeFx.PUFF, COLOR_SMOKE, 8, 2.8, 0.9, 0.95, -1.5)
		CentipedeFx.burst(host, engine, CentipedeFx.SHARD, COLOR_PAINT, 9, 7.5, 0.8, 0.24, 14.0)
		CentipedeFx.burst(host, engine, CentipedeFx.SHARD, COLOR_RUST, 6, 6.5, 0.8, 0.20, 14.0)
		CentipedeFx.burst(host, engine, CentipedeFx.PETAL, COLOR_GRASS, 8, 2.8, 1.3, 0.19, -0.3)
		CentipedeFx.burst(host, jug, CentipedeFx.SHARD, COLOR_GLASS, 8, 5.0, 0.6, 0.15, 13.0)
		CentipedeFx.burst(host, jug, CentipedeFx.DROP, COLOR_COOLANT, 10, 4.2, 0.6, 0.20, 12.0)
		CentipedeFx.puddle(host, Vector3(jug.x, ww.global_position.y, jug.z), 0.75, 2.6, COLOR_COOLANT, Color("#17576B"), 0.75)
		CentipedeFx.shockwave(host, ground, 1.7, COLOR_WARN, 0.32)
		CentipedeFx.dust_ring(host, ground, 0.6, COLOR_DUST, 10, 2.4)
		_trauma(0.24)
	elif _death_step == 2 and _clock >= _next_puff:
		_next_puff = _clock + 0.24
		CentipedeFx.burst(host, bone_position(&"Engine"), CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.2, 1.0, 0.45, -1.3, Vector3.UP, 20.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_puff = _clock
	_next_smoke = _clock
	_death_step = 0
	if to != &"Charge_Run":
		_steered = false
		_release_furrow()
	if to not in [&"Spin_Windup", &"Spin_Attack"]:
		_clear_disc()


## Paint chips on every hit it feels, away from the blow.
func _on_hit_received(hit_data: HitData) -> void:
	var host := ww.get_parent()
	if host == null or _state == &"Death":
		return
	var away := Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z)
	var at := bone_position(&"Torso") + Vector3(0.0, 0.25, 0.0) - away * 0.3
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_PAINT, 4, 4.5, 0.45, 0.15, 14.0, away + Vector3.UP * 0.7, 40.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_SPARK, 5, 6.5, 0.22, 0.16, 8.0, away + Vector3.UP * 0.4, 45.0)
	if ww.health.damage_multiplier > 1.0:
		CentipedeFx.burst(host, bone_position(&"Coolant_Jug"), CentipedeFx.DROP, COLOR_COOLANT, 4, 3.2, 0.5, 0.16, 12.0)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := ww.get_parent()
	if host == null:
		return
	var center := ww.global_position + Vector3(0.0, 0.85, 0.0)
	var ground := ww.global_position + Vector3(0.0, 0.08, 0.0)
	var forward := ww.movement.get_forward()
	match event_name:
		&"charge_heading_locked":
			_star(bone_position(&"Saw_Blade"), Color.WHITE, 1.2)
			CentipedeFx.burst(host, bone_position(&"Stack_Flap"), CentipedeFx.PUFF, COLOR_FLAME, 4, 3.5, 0.2, 0.42, 0.0, Vector3.UP, 15.0)
		&"charge_run_start":
			_steered = false
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 9, 4.2, 0.55, 0.7, -0.6, (Vector3.UP * 0.4 - forward).normalized(), 35.0)
			CentipedeFx.burst(host, ground, CentipedeFx.SHARD, COLOR_FLOOR, 7, 6.0, 0.55, 0.19, 14.0, (Vector3.UP * 0.7 - forward).normalized(), 35.0)
			CentipedeFx.shockwave(host, ground, 1.1, COLOR_WARN, 0.22)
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
			CentipedeFx.burst(host, ground + forward * 0.3, CentipedeFx.PUFF, COLOR_DUST, 6, 3.2, 0.5, 0.6, -0.5, forward + Vector3.UP * 0.4, 40.0)
			CentipedeFx.burst(host, ground + forward * 0.3, CentipedeFx.SHARD, COLOR_FLOOR, 4, 4.5, 0.45, 0.16, 14.0, forward + Vector3.UP, 35.0)
		&"wall_crash_impact":
			_wall_crash(payload["direction"], payload["wedged"])
		&"wall_crash_recover":
			CentipedeFx.burst(host, bone_position(&"Stack_Flap"), CentipedeFx.PUFF, COLOR_SMOKE, 4, 3.2, 0.6, 0.45, -1.4, Vector3.UP, 20.0)
			CentipedeFx.burst(host, bone_position(&"Stack_Flap"), CentipedeFx.PUFF, COLOR_FLAME, 3, 3.0, 0.2, 0.36, 0.0, Vector3.UP, 12.0)
		&"spin_telegraph":
			_clear_disc()
			_disc = CentipedeFx.telegraph(host, ground, payload["radius"], payload["duration"], COLOR_WARN)
		&"spin_broken":
			_star(center, COLOR_GOLD, 2.2)
			CentipedeFx.burst(host, bone_position(&"Saw_Blade"), CentipedeFx.SHARD, COLOR_STEEL, 10, 6.0, 0.6, 0.2, 14.0)
		&"spin_slash":
			_clear_disc()
			_spin_slash(payload["radius"])
		&"weed_wacker_death":
			_star(center, COLOR_WARN, 1.7)
			CentipedeFx.burst(host, bone_position(&"Saw_Blade"), CentipedeFx.SPARK, COLOR_SPARK, 14, 8.5, 0.35, 0.34, 8.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_PAINT, 6, 5.5, 0.6, 0.18, 14.0)
			CentipedeFx.burst(host, bone_position(&"Coolant_Jug"), CentipedeFx.DROP, COLOR_COOLANT, 6, 3.6, 0.6, 0.18, 12.0)
			CentipedeFx.arc(host, center, center + Vector3(0.4, 0.5, 0.0), COLOR_ARC, 0.05, 0.12)


func _wall_crash(into: Vector3, wedged: bool) -> void:
	var host := ww.get_parent()
	var front := ww.global_position + Vector3(0.0, 0.95, 0.0) + into * 0.6
	var ground := ww.global_position + Vector3(0.0, 0.08, 0.0)
	var spray := Vector3.UP * 0.6 - into
	_star(front, COLOR_GOLD, 2.4)
	CentipedeFx.burst(host, front, CentipedeFx.SPARK, COLOR_SPARK, 18, 9.0, 0.35, 0.38, 9.0, spray, 60.0)
	CentipedeFx.burst(host, front, CentipedeFx.PUFF, COLOR_DUST, 7, 2.8, 0.6, 0.8, -0.5, spray, 70.0)
	CentipedeFx.shockwave(host, ground + into * 0.4, 1.9, COLOR_GOLD, 0.3)
	if wedged:
		CentipedeFx.burst(host, front, CentipedeFx.SHARD, COLOR_STEEL, 12, 6.5, 0.6, 0.2, 14.0, spray, 55.0)
	else:
		var jug := bone_position(&"Coolant_Jug") + Vector3(0.0, 0.15, 0.0)
		CentipedeFx.burst(host, front, CentipedeFx.SHARD, COLOR_FLOOR, 8, 5.5, 0.6, 0.2, 14.0, spray, 55.0)
		CentipedeFx.burst(host, jug, CentipedeFx.DROP, COLOR_COOLANT, 14, 4.8, 0.7, 0.22, 13.0)
		CentipedeFx.burst(host, jug, CentipedeFx.SHARD, COLOR_GLASS, 6, 4.5, 0.55, 0.13, 13.0)
		CentipedeFx.puddle(host, ww.global_position - into * 0.35, 0.65, ww.charge_attack.wall_crash_stun_duration + 0.6, COLOR_COOLANT, Color("#17576B"), 0.7)
	_trauma(0.3)


## The hit covers the whole disc at once, so the crescent is quick and the floor ring shows its true reach.
func _spin_slash(radius: float) -> void:
	var host := ww.get_parent()
	var ground := ww.global_position + Vector3(0.0, 0.08, 0.0)
	var turn := ww.global_transform.basis.orthonormalized()
	var duration := ww.charge_attack.spin_duration
	CentipedeFx.slash(host, Transform3D(turn, ground + Vector3(0.0, 0.70, 0.0)), radius * 0.42, radius, -60.0, 350.0, COLOR_HOT, duration * 0.9)
	CentipedeFx.slash(host, Transform3D(turn, ground + Vector3(0.0, 0.45, 0.0)), radius * 0.30, radius * 0.62, -100.0, 350.0, COLOR_WARN, duration)
	CentipedeFx.shockwave(host, ground, radius, COLOR_WARN, 0.3, 0.16)
	CentipedeFx.dust_ring(host, ground, radius * 0.6, COLOR_DUST, 10, 3.2)
	var chips := CentipedeFx.burst(host, ground + Vector3(0.0, 0.2, 0.0), CentipedeFx.PETAL, COLOR_GRASS, 12, 7.0, 0.6, 0.18, 6.0, Vector3.UP, 85.0)
	chips.flatness = 0.4
	CentipedeFx.burst(host, ground + Vector3(0.0, 0.5, 0.0), CentipedeFx.SPARK, COLOR_SPARK, 14, 10.0, 0.26, 0.36, 5.0, Vector3.UP, 88.0)
	_trauma(0.18)


func _clear_disc() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = null


func _exit_tree() -> void:
	_clear_disc()
	if is_instance_valid(_furrow):
		_furrow.queue_free()
	_furrow = null


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(ww.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


func _find_bones() -> void:
	var found := ww.model_root.find_children("*", "Skeleton3D", true, false)
	_skeleton = found[0] as Skeleton3D if not found.is_empty() else null
	if _skeleton == null:
		return
	for bone: StringName in [&"Saw_Blade", &"Stack_Flap", &"Engine", &"Coolant_Jug", &"Torso", &"Foot_L", &"Foot_R"]:
		_bones[bone] = _skeleton.find_bone(bone)


func _bone_transform(bone: StringName) -> Transform3D:
	var index: int = _bones.get(bone, -1)
	if index < 0:
		return Transform3D(Basis.IDENTITY, ww.global_position + Vector3(0.0, 0.85, 0.0))
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(index)


func _build_blur() -> void:
	_blur_material = ShaderMaterial.new()
	_blur_material.shader = BLUR_SHADER
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * BLUR_REACH * 2.0
	_blur = _add_mesh(plane, _blur_material)


func _build_stars() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = CentipedeFx.STAR
	mat.albedo_color = COLOR_DIZZY
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.30
	for i in range(3):
		_stars.append(_add_mesh(quad, mat))


func _add_mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	mi.visible = false
	add_child(mi)
	return mi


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
