class_name PrunerVfx
extends Node3D
## Every visual effect of The Pruner. Listens to its combat_vfx_event, health and state changes; holds no gameplay.
## Hot pink is danger for the player, white is steel, amber means the blades are stuck and it is open.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const COLOR_STEEL := Color("#EAF4FF")
const COLOR_AMBER := Color("#FF9E2C")
const COLOR_BRASS := Color("#D9AE5C")
const COLOR_IVORY := Color("#DBD7CC")
const COLOR_SAP := Color("#5BA84A")
const COLOR_STEAM := Color(0.86, 0.92, 0.92, 0.55)
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)
const COLOR_GHOST := Color(1.0, 0.04, 0.24, 0.38)
const LANE_WIDTH := 0.95
const LANE_LENGTH := 7.6
const GHOST_INTERVAL := 0.045
const FALL_TIME := 0.52
## Corner angle of each half of the X, from straight ahead.
const CROSS_ANGLE := 48.0

var pruner: PrunerEnemy
var _danger := PrunerEnemy.COLOR_DANGER_CRIMSON
var _lane_material := ShaderMaterial.new()
var _afterimage: ModelAfterimage
var _cuts: Array[FloorRibbonTrail] = []
var _blades: Array[Node3D] = []
var _gleams: Array[Sprite3D] = []
var _steel: StandardMaterial3D
var _optic: StandardMaterial3D
var _snip_disc: MeshInstance3D
var _state: StringName = &""
var _clock: float = 0.0
var _state_time: float = 0.0
var _next_puff: float = 0.0
var _next_ghost: float = 0.0
var _snap_flash: float = 0.0
var _has_fallen: bool = false


func setup(p_pruner: PrunerEnemy) -> void:
	pruner = p_pruner
	_lane_material.shader = LANE_SHADER
	_lane_material.set_shader_parameter(&"color", _danger)
	pruner.dash_lane_decal.material_override = _lane_material
	pruner.dash_lane_decal.top_level = true
	_afterimage = ModelAfterimage.new(pruner.model_root, ["Optic", "Knee", "Bolt", "Piston", "Trim", "Elbow", "HipBall"])
	for side: String in ["L", "R"]:
		_blades.append(pruner.model_root.find_child("Pruner_BladeUpper%s_Pivot" % side, true, false) as Node3D)
		var cut := FloorRibbonTrail.new(20, 0.085)
		add_child(cut)
		_cuts.append(cut)
		var gleam := Sprite3D.new()
		gleam.texture = CentipedeFx.GLOW
		gleam.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		gleam.no_depth_test = true
		gleam.visible = false
		add_child(gleam)
		_gleams.append(gleam)
	_collect_glows()
	pruner.combat_vfx_event.connect(_on_vfx_event)
	pruner.health.damaged.connect(_on_damaged)
	pruner.state_machine.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	if pruner == null:
		return
	_clock += delta
	_state_time += delta
	_snap_flash = move_toward(_snap_flash, 0.0, delta * 7.0)
	if pruner.dash_lane_decal.visible:
		_update_lane()
	_update_glows(delta)
	_update_gleams()
	var dashing := _state in [&"DashSlash_DashLoop", &"DashSlash_XCross"]
	var side := pruner.global_transform.basis.x * 0.34
	for i in _cuts.size():
		_cuts[i].advance(pruner.global_position + (side if i == 1 else -side), dashing, _danger)
	if _state == &"DashSlash_DashLoop" and _clock >= _next_ghost:
		_next_ghost = _clock + GHOST_INTERVAL
		_afterimage.spawn(pruner.get_parent(), COLOR_GHOST, 0.3)
	if _state == &"Death" and not _has_fallen and _state_time >= FALL_TIME:
		_has_fallen = true
		_on_fallen()
	if _clock >= _next_puff:
		_update_timed_puffs()


## The lane follows the locked direction, stops at walls and is full when the dash starts.
func _update_lane() -> void:
	var data := pruner.dash_slash_data
	var direction := pruner.get_locked_dash_direction()
	var ground := pruner.global_position + Vector3(0.0, 0.08, 0.0)
	var length := LANE_LENGTH
	var from := pruner.global_position + Vector3(0.0, 0.9, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length, 1, [pruner.get_rid()])
	var wall := pruner.get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		length = maxf(from.distance_to(wall["position"]), 1.0)
	var lane_basis := Basis(direction * length, Vector3.UP, direction.cross(Vector3.UP) * LANE_WIDTH)
	pruner.dash_lane_decal.global_transform = Transform3D(lane_basis, ground + direction * length * 0.5)
	_lane_material.set_shader_parameter(&"path_length", length)
	_lane_material.set_shader_parameter(&"progress", clampf(_state_time / data.telegraph_duration, 0.0, 1.0))
	var locked := _state_time >= data.tracking_lock_time
	_lane_material.set_shader_parameter(&"color", _danger.lerp(Color.WHITE, 0.35) if locked and fmod(_clock, 0.1) < 0.05 else _danger)


func _update_glows(delta: float) -> void:
	var steel := COLOR_STEEL
	var heat := 0.0
	var optic := 2.0
	match _state:
		&"DashSlash_DoubleSnap":
			heat = 0.25 + 1.6 * _snap_flash
			optic = 5.0
		&"DashSlash_DashLoop", &"DashSlash_XCross":
			steel = _danger.lerp(Color.WHITE, 0.35)
			heat = 1.8
			optic = 6.0
		&"DashSlash_BladeLock":
			steel = COLOR_AMBER
			heat = 1.8 * (1.0 - clampf(_state_time / pruner.dash_slash_data.blade_lock_duration, 0.0, 1.0))
			optic = 1.4 if fmod(_clock, 0.21) < 0.06 else 0.1
		&"QuickSnip_Melee":
			heat = 0.6 + _snap_flash
			optic = 4.0
		&"Hit_React":
			optic = 0.3
		&"Death":
			optic = 0.0
	var follow := clampf(delta * 22.0, 0.0, 1.0)
	if _steel != null:
		_steel.emission = _steel.emission.lerp(steel, follow)
		_steel.emission_energy_multiplier = lerpf(_steel.emission_energy_multiplier, heat, follow)
	if _optic != null:
		_optic.emission_energy_multiplier = lerpf(_optic.emission_energy_multiplier, optic, follow)


## A gleam runs up one blade just before each snap.
func _update_gleams() -> void:
	var data := pruner.dash_slash_data
	var starts: Array[float] = [0.0, data.first_snap_time]
	var ends: Array[float] = [data.first_snap_time, data.second_snap_time]
	for i in _gleams.size():
		var f := inverse_lerp(starts[i], ends[i], _state_time)
		_gleams[i].visible = _state == &"DashSlash_DoubleSnap" and f >= 0.0 and f <= 1.0
		if _gleams[i].visible:
			_gleams[i].global_position = _blade_point(i, f)
			_gleams[i].pixel_size = 0.003 + 0.008 * f


func _update_timed_puffs() -> void:
	var host := pruner.get_parent_node_3d()
	var back := pruner.global_transform.basis.z
	var ground := pruner.global_position + Vector3(0.0, 0.08, 0.0)
	match _state:
		&"Idle":
			_next_puff = _clock + 1.1
			CentipedeFx.burst(host, _blade_point(randi() % 2, 1.0), CentipedeFx.DROP, COLOR_SAP, 1, 0.2, 0.6, 0.13, 9.0)
		&"Move_Stalk":
			_next_puff = _clock + 0.35
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, Color(COLOR_DUST, 0.35), 2, 0.8, 0.4, 0.28, -0.4)
			CentipedeFx.burst(host, _blade_point(randi() % 2, 1.0), CentipedeFx.DROP, COLOR_SAP, 1, 0.2, 0.6, 0.12, 9.0)
		&"DashSlash_DoubleSnap":
			_next_puff = _clock + 0.13
			CentipedeFx.burst(host, ground + back * 0.2, CentipedeFx.PUFF, Color(COLOR_DUST, 0.45), 2, 1.8, 0.4, 0.36, -0.5, back + Vector3.UP * 0.3, 30.0)
		&"DashSlash_DashLoop":
			_next_puff = _clock + 0.05
			var side := pruner.global_transform.basis.x * randf_range(-0.4, 0.4)
			CentipedeFx.burst(host, ground + side, CentipedeFx.SPARK, COLOR_STEEL, 4, 7.0, 0.26, 0.2, 9.0, back + Vector3.UP * 0.5, 28.0)
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, Color(COLOR_DUST, 0.5), 2, 1.5, 0.45, 0.5, -0.6)
		&"DashSlash_BladeLock":
			_next_puff = _clock + 0.08
			CentipedeFx.burst(host, _blades_middle(), CentipedeFx.SPARK, COLOR_AMBER, 4, 5.0, 0.26, 0.17, 10.0, Vector3.UP - back * 0.4, 65.0)
			CentipedeFx.burst(host, pruner.global_position + Vector3(0.0, 1.45, 0.0) + back * 0.2, CentipedeFx.PUFF, COLOR_STEAM, 1, 2.2, 0.5, 0.45, -2.0, Vector3.UP + back * 0.8, 40.0)
		&"Death":
			_next_puff = _clock + 0.1
			if _state_time < 0.9:
				var height := lerpf(1.3, 0.3, clampf(_state_time / FALL_TIME, 0.0, 1.0))
				CentipedeFx.burst(host, pruner.global_position + Vector3(0.0, height, 0.0), CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.4, 0.7, 0.5, -1.6)
				CentipedeFx.burst(host, _blades_middle(), CentipedeFx.SPARK, COLOR_AMBER, 2, 4.0, 0.24, 0.15, 9.0)


func _on_state_changed(from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_puff = _clock + (0.5 if to == &"Idle" else 0.0)
	_next_ghost = _clock
	if to != &"QuickSnip_Melee":
		_clear_snip_disc()
	if from == &"Move_Backstep" and to != &"Death":
		CentipedeFx.dust_ring(pruner.get_parent(), pruner.global_position + Vector3(0.0, 0.08, 0.0), 0.25, Color(COLOR_DUST, 0.5), 7, 1.4, 0.4, 0.4)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := pruner.get_parent_node_3d()
	if host == null:
		return
	var center := pruner.global_position + Vector3(0.0, 1.0, 0.0)
	var ground := pruner.global_position + Vector3(0.0, 0.08, 0.0)
	var forward := pruner.movement.get_forward()
	match event_name:
		&"pruner_snap_glint":
			var snap: int = payload["snap"]
			var tip := _blade_point(snap - 1, 0.8)
			_snap_flash = 1.0
			SteelFx.glint(host, tip, COLOR_STEEL, 1.9 if snap == 1 else 2.6, 0.2)
			CentipedeFx.burst(host, tip, CentipedeFx.SPARK, COLOR_STEEL, 7 if snap == 1 else 11, 6.5, 0.24, 0.19, 7.0, forward + Vector3.UP * 0.6, 60.0)
		&"pruner_dash_start":
			var direction: Vector3 = payload["direction"]
			SteelFx.glint(host, center, _danger, 2.4, 0.16, 0.0)
			CentipedeFx.shockwave(host, ground, 1.3, _danger, 0.24)
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 8, 4.4, 0.5, 0.65, -0.6, Vector3.UP * 0.35 - direction, 32.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_STEEL, 8, 9.0, 0.24, 0.24, 0.0, -direction, 22.0)
			_trauma(0.08)
		&"pruner_xcross_slash":
			_cross_slash(payload["direction"])
		&"pruner_blade_lock":
			SteelFx.glint(host, _blades_middle(), COLOR_AMBER, 2.2, 0.24, 0.0)
			CentipedeFx.burst(host, _blades_middle(), CentipedeFx.SPARK, COLOR_AMBER, 14, 7.0, 0.32, 0.2, 9.0, Vector3.UP + forward * 0.4, 70.0)
			CentipedeFx.burst(host, center + Vector3(0.0, 0.4, 0.0), CentipedeFx.PUFF, COLOR_STEAM, 5, 2.6, 0.55, 0.55, -1.5, Vector3.UP - forward, 60.0)
		&"pruner_quick_snip":
			_clear_snip_disc()
			var data := pruner.quick_snip_data
			_snip_disc = CentipedeFx.telegraph(host, ground + forward * 0.95, 0.85, data.telegraph_duration, _danger)
			CentipedeFx.free_after(_snip_disc, data.telegraph_duration + 0.04)
			SteelFx.glint(host, _blade_point(1, 0.9), _danger, 1.4, 0.18, 0.0)
		&"pruner_snip_cut":
			var direction: Vector3 = payload["direction"]
			var at := SteelFx.toward_camera(host, center + direction * 0.05, 1.4)
			var bite := center + direction * 1.35
			_snap_flash = 1.0
			CentipedeFx.slash(host, Transform3D(Basis.looking_at(direction), at), 0.85, 1.75, 62.0, -124.0, _danger, 0.17, 0.2)
			CentipedeFx.slash(host, Transform3D(Basis.looking_at(direction), at - Vector3(0.0, 0.12, 0.0)), 1.2, 1.7, -58.0, 116.0, COLOR_STEEL, 0.15, -0.2)
			SteelFx.glint(host, SteelFx.toward_camera(host, bite, 1.2), COLOR_STEEL, 2.0)
			CentipedeFx.burst(host, bite, CentipedeFx.SPARK, COLOR_STEEL, 9, 7.0, 0.22, 0.18, 7.0, direction + Vector3.UP * 0.4, 50.0)
		&"pruner_backstep":
			var direction: Vector3 = payload["direction"]
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_DUST, 8, 3.6, 0.5, 0.55, -0.6, Vector3.UP * 0.5 - direction, 38.0)
			CentipedeFx.burst(host, ground + Vector3(0.0, 0.5, 0.0), CentipedeFx.PUFF, COLOR_STEAM, 4, 3.0, 0.35, 0.35, -1.0, -direction, 25.0)
			CentipedeFx.burst(host, ground, CentipedeFx.SPARK, COLOR_STEEL, 5, 4.5, 0.2, 0.14, 8.0, Vector3.UP * 0.4 - direction, 30.0)
			_afterimage.spawn(host, Color(COLOR_STEEL, 0.28), 0.24)
		&"pruner_death":
			_star(center + Vector3(0.0, 0.3, 0.0), COLOR_AMBER, 1.6)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_AMBER, 14, 8.0, 0.35, 0.21, 8.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_IVORY, 10, 6.0, 0.7, 0.2, 14.0)
			CentipedeFx.burst(host, center, CentipedeFx.SHARD, COLOR_BRASS, 7, 5.0, 0.7, 0.16, 14.0)
			CentipedeFx.burst(host, center + Vector3(0.0, 0.3, 0.0), CentipedeFx.PUFF, COLOR_STEAM, 6, 3.4, 0.6, 0.7, -1.4)
			_trauma(0.12)


## Two blades cross ahead of the Pruner in one instant; the same X stays burnt into the floor for a moment.
func _cross_slash(direction: Vector3) -> void:
	var host := pruner.get_parent_node_3d()
	var middle := pruner.global_position + direction * 1.25
	var air := SteelFx.toward_camera(host, middle + Vector3(0.0, 1.1, 0.0), 1.7)
	for turn: float in [1.0, -1.0]:
		var facing := direction.rotated(Vector3.UP, deg_to_rad(CROSS_ANGLE) * turn)
		var along := facing.cross(Vector3.UP)
		CentipedeFx.slash(host, Transform3D(Basis.looking_at(facing), air - facing * 2.3), 1.95, 2.6, -42.0 * turn, 84.0 * turn, _danger, 0.22, 0.12)
		SteelFx.cut(host, air, along, 4.2, 0.42, _danger, 0.2)
		SteelFx.cut(host, middle + Vector3(0.0, 0.09 + 0.01 * turn, 0.0), along, 3.3, 0.16, COLOR_AMBER, 0.6)
	CentipedeFx.burst(host, middle + Vector3(0.0, 1.1, 0.0), CentipedeFx.SPARK, COLOR_STEEL, 14, 9.5, 0.26, 0.22, 6.0, direction + Vector3.UP * 0.3, 70.0)
	CentipedeFx.dust_ring(host, middle + Vector3(0.0, 0.08, 0.0), 0.6, Color(COLOR_DUST, 0.5), 8, 2.4, 0.5, 0.4)
	_trauma(0.14)


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	var host := pruner.get_parent_node_3d()
	if host == null:
		return
	var away := hit_data.knockback_direction if hit_data != null else pruner.global_transform.basis.z
	var heavy := hit_data != null and hit_data.is_heavy()
	var at := pruner.global_position + Vector3(0.0, 1.2, 0.0) - away * 0.15
	var spray := away + Vector3.UP * 0.4
	_star(at, COLOR_AMBER if heavy else COLOR_STEEL, 1.3 if heavy else 0.8)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_BRASS, 12 if heavy else 7, 7.0, 0.25, 0.18, 8.0, spray, 42.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_IVORY, 6 if heavy else 3, 4.5, 0.5, 0.15, 14.0, spray, 45.0)
	if heavy:
		CentipedeFx.burst(host, at, CentipedeFx.PUFF, COLOR_STEAM, 4, 2.4, 0.45, 0.45, -1.4, spray, 50.0)


func _on_fallen() -> void:
	var host := pruner.get_parent_node_3d()
	var ground := pruner.global_position + Vector3(0.0, 0.1, 0.0)
	CentipedeFx.dust_ring(host, ground, 0.45, COLOR_DUST, 10, 2.6, 0.6, 0.5)
	CentipedeFx.burst(host, ground, CentipedeFx.SPARK, COLOR_AMBER, 9, 5.5, 0.28, 0.17, 9.0)
	CentipedeFx.burst(host, ground, CentipedeFx.SHARD, COLOR_BRASS, 6, 3.6, 0.6, 0.16, 13.0)


## Point on the left (0) or right (1) shears; `along` runs from the bolt to the tip.
func _blade_point(index: int, along: float) -> Vector3:
	var blade := _blades[index]
	if blade == null:
		return pruner.global_position + Vector3(0.0, 1.2, 0.0)
	return blade.global_transform * Vector3(0.0, 0.03, lerpf(0.0, 0.66, along))


func _blades_middle() -> Vector3:
	return (_blade_point(0, 0.55) + _blade_point(1, 0.55)) * 0.5


func _clear_snip_disc() -> void:
	if is_instance_valid(_snip_disc):
		_snip_disc.queue_free()
	_snip_disc = null


func _exit_tree() -> void:
	_clear_snip_disc()


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(pruner.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copies of the blade steel and optic materials, so each Pruner lights up by itself.
func _collect_glows() -> void:
	for node in pruner.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.contains("ShearSteel"):
				if _steel == null:
					_steel = _own_glow(mat, COLOR_STEEL, 0.0)
				mi.set_surface_override_material(i, _steel)
			elif mat.resource_name.contains("CrimsonOptic"):
				if _optic == null:
					_optic = _own_glow(mat, _danger, 2.0)
				mi.set_surface_override_material(i, _optic)


func _own_glow(mat: StandardMaterial3D, color: Color, energy: float) -> StandardMaterial3D:
	var own := mat.duplicate() as StandardMaterial3D
	own.emission_enabled = true
	own.emission = color
	own.emission_energy_multiplier = energy
	return own
