class_name MagnetWenchVfx
extends Node3D
## Every visual effect of The Magnet-Wench; holds no gameplay.
## Orange is the magnet at work, #FF2A5F the locked shot, yellow the jammed winch that is open to punishment.
## Also keeps the bolted tripod still while the winch above it turns.

const COLOR_MAGNET := Color("#FF7A22")
const COLOR_SPARK := Color("#FF9E2C")
const COLOR_DANGER := Color("#FF2A5F")
const COLOR_CORE := Color(1.0, 0.86, 0.62)
const COLOR_JAM := Color("#FFE14D")
const COLOR_OCHRE := Color("#C08A34")
const COLOR_IRON := Color("#6B645C")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.75)
## Same width as the hook's hit sphere.
const LANE_WIDTH := 0.84
const DEATH_CRASH_TIME := 0.56

static var _ring_mesh: TorusMesh = null
static var _lane_mesh: PlaneMesh = null

var winch: MagnetWenchEnemy
var _skeleton: Skeleton3D = null
var _base_bone: int = -1
var _planted_yaw: float = 0.0
var _held_parts: Array[MeshInstance3D] = []
var _eye: StandardMaterial3D = null
var _coil: StandardMaterial3D = null
var _lane: MeshInstance3D = null
var _scrap_in: CPUParticles3D = null
var _glow_in: CPUParticles3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _state_time: float = 0.0
var _next_tick: float = 0.0
var _next_ring: float = 0.0
var _locked: bool = false
var _reeling: bool = false
var _crashed: bool = false
var _flinch: Tween = null


func setup(p_winch: MagnetWenchEnemy) -> void:
	winch = p_winch
	_skeleton = winch.model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_base_bone = _skeleton.find_bone("Base")
	_planted_yaw = winch.global_rotation.y
	for found in winch.model_root.find_children("*", "MeshInstance3D", true, false):
		if found.name in [&"Wench_Magnet", &"Wench_Prongs", &"Wench_Chain"]:
			_held_parts.append(found as MeshInstance3D)
	_eye = _own_glow("EyeGlow", COLOR_SPARK)
	_coil = _own_glow("CoilGlow", COLOR_MAGNET)
	_scrap_in = _make_inflow(CentipedeFx.SHARD, COLOR_IRON, 16, 0.24)
	_glow_in = _make_inflow(CentipedeFx.GLOW, Color(COLOR_MAGNET, 0.8), 10, 0.34)
	winch.combat_vfx_event.connect(_on_vfx_event)
	winch.state_machine.state_changed.connect(_on_state_changed)
	winch.hook_launched.connect(_on_hook_launched)
	winch.player_hooked.connect(_on_player_hooked)
	winch.health.damaged.connect(_on_damaged)


func get_bone_position(bone: StringName) -> Vector3:
	var index := _skeleton.find_bone(bone)
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(index).origin


## Lane of the coming shot, cut short at the first wall. The fill reaches its end as the hook leaves.
func show_lane(direction: Vector3) -> void:
	var host := winch.get_parent()
	if host == null:
		return
	if not is_instance_valid(_lane):
		if _lane_mesh == null:
			_lane_mesh = PlaneMesh.new()
			_lane_mesh.size = Vector2(1.0, LANE_WIDTH)
		_lane = MeshInstance3D.new()
		_lane.name = "MagnetWenchTelegraphLine"
		_lane.mesh = _lane_mesh
		_lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = CentipedeFx.LANE_SHADER
		mat.set_shader_parameter(&"color", COLOR_SPARK)
		_lane.material_override = mat
		host.add_child(_lane)
		CentipedeFx.animate(_lane, &"progress", 0.0, 1.0, winch.hook_data.windup_duration, false)
	var length := winch.hook_data.max_hook_range + 0.7
	var from := winch.global_position + Vector3(0.0, winch.hook_data.launch_height, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length, 1, [winch.get_rid()])
	var wall := winch.get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		length = from.distance_to(wall.position)
	(_lane.material_override as ShaderMaterial).set_shader_parameter(&"path_length", length)
	var middle := Vector3(from.x, winch.global_position.y + 0.09, from.z) + direction * length * 0.5
	_lane.global_transform = Transform3D(Basis(direction * length, Vector3.UP, direction.cross(Vector3.UP)), middle)


func clear_lane() -> void:
	if is_instance_valid(_lane):
		_lane.queue_free()
	_lane = null


func _process(delta: float) -> void:
	if winch == null:
		return
	_clock += delta
	_state_time += delta
	_skeleton.set_bone_pose_rotation(_base_bone, Quaternion(Vector3.UP, _planted_yaw - winch.global_rotation.y))
	_update_glow(delta)
	var magnet := _magnet_position()
	_scrap_in.global_position = magnet
	_glow_in.global_position = magnet
	if _clock >= _next_tick:
		_tick(magnet)
	if _state == &"Hook_Windup" and _clock >= _next_ring:
		_next_ring = _clock + 0.12
		_field_ring(magnet, _magnet_axis(), 1.15, 0.30, 0.22, COLOR_DANGER if _locked else COLOR_MAGNET)
	if _state == &"Death" and not _crashed and _state_time >= DEATH_CRASH_TIME:
		_crash()


func _update_glow(delta: float) -> void:
	var eye := 1.7
	var coil := 1.5 + 0.4 * sin(_clock * 3.0)
	var eye_color := COLOR_SPARK
	match _state:
		&"Hook_Windup":
			coil = lerpf(1.5, 5.0, clampf(_state_time / 0.5, 0.0, 1.0))
			eye = 3.4 if fmod(_clock, 0.12) < 0.07 else 1.2
			eye_color = COLOR_DANGER if _locked else COLOR_SPARK
		&"Hook_LaunchAndPull":
			eye = 3.0
			eye_color = COLOR_DANGER
		&"Hook_MissStuck":
			eye = 2.4 if fmod(_clock, 0.24) < 0.08 else 0.35
			eye_color = COLOR_JAM
		&"Hit_React":
			eye = 0.4
		&"Death":
			var flicker := 1.6 if _state_time < DEATH_CRASH_TIME and fmod(_clock, 0.13) < 0.05 else 0.0
			eye = flicker
			coil = flicker
			_coil.albedo_color = Color(0.35, 0.3, 0.28)
	var blend := clampf(delta * 18.0, 0.0, 1.0)
	_eye.emission = _eye.emission.lerp(eye_color, blend)
	_eye.albedo_color = _eye.emission * 0.4
	_eye.emission_energy_multiplier = lerpf(_eye.emission_energy_multiplier, eye, blend)
	_coil.emission_energy_multiplier = lerpf(_coil.emission_energy_multiplier, coil, blend)


## Small repeated effects of the running state.
func _tick(magnet: Vector3) -> void:
	var host := winch.get_parent()
	_next_tick = _clock + 0.1
	match _state:
		&"Idle":
			_next_tick = _clock + randf_range(0.45, 0.9)
			_crackle(magnet, 0.03)
			CentipedeFx.burst(host, _exhaust(), CentipedeFx.PUFF, Color(COLOR_SMOKE, 0.4), 1, 1.0, 0.8, 0.34, -0.9)
		&"Hook_Windup":
			_next_tick = _clock + 0.05
			_crackle(magnet, 0.05)
			CentipedeFx.burst(host, get_bone_position(&"Drum"), CentipedeFx.SPARK, COLOR_SPARK, 2, 5.0, 0.22, 0.16, 8.0)
			CentipedeFx.burst(host, _exhaust(), CentipedeFx.PUFF, Color(COLOR_SMOKE, 0.35), 1, 2.0, 0.4, 0.26, -1.5, -winch.locked_aim_direction + Vector3.UP * 0.6, 14.0)
		&"Hook_LaunchAndPull":
			_next_tick = _clock + 0.06
			var out := winch.locked_aim_direction
			var wheel := get_bone_position(&"Sheave")
			if _reeling:
				# The chain screams over the wheel and the drum smokes.
				CentipedeFx.burst(host, wheel, CentipedeFx.SPARK, COLOR_CORE, 5, 8.0, 0.28, 0.2, 10.0, -out + Vector3.UP * 0.5, 34.0)
				CentipedeFx.burst(host, get_bone_position(&"Drum"), CentipedeFx.SPARK, COLOR_SPARK, 3, 6.0, 0.25, 0.18, 9.0, -out + Vector3.UP, 40.0)
				CentipedeFx.burst(host, _exhaust(), CentipedeFx.PUFF, COLOR_SMOKE, 1, 3.2, 0.5, 0.5, -1.5, Vector3.UP, 14.0)
			else:
				CentipedeFx.burst(host, wheel, CentipedeFx.SPARK, COLOR_SPARK, 3, 6.0, 0.24, 0.17, 9.0, out + Vector3.UP * 0.4, 30.0)
		&"Hook_MissStuck":
			_next_tick = _clock + 0.11
			var drum := get_bone_position(&"Drum")
			CentipedeFx.burst(host, drum, CentipedeFx.SPARK, COLOR_JAM, 4, 6.0, 0.28, 0.18, 9.0)
			CentipedeFx.burst(host, drum + Vector3(0.0, 0.15, 0.0), CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.8, 0.7, 0.55, -1.4, Vector3.UP, 20.0)
			CentipedeFx.arc(host, drum + _scatter(0.35), drum + _scatter(0.55), COLOR_JAM, 0.04, 0.09)
			if randf() < 0.4:
				var star := CentipedeFx.burst(host, drum + Vector3(0.0, 0.55, 0.0) + _scatter(0.35), CentipedeFx.STAR, COLOR_JAM, 1, 0.7, 0.45, 0.42, 0.0)
				star.scale_amount_min = 0.9
		&"Death":
			_next_tick = _clock + (0.07 if not _crashed else 0.4)
			var hull := winch.global_position + Vector3(0.0, 1.0 if not _crashed else 0.7, 0.0)
			if not _crashed:
				CentipedeFx.arc(host, hull + _scatter(0.5), hull + _scatter(0.7), COLOR_JAM if randf() < 0.5 else Color("#40C4FF"), 0.045, 0.09)
				CentipedeFx.burst(host, hull + _scatter(0.4), CentipedeFx.SPARK, COLOR_SPARK, 3, 6.0, 0.28, 0.2, 9.0)
			if _state_time < 3.0:
				CentipedeFx.burst(host, hull, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.5, 0.9, 0.7, -1.3, Vector3.UP, 16.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_tick = _clock
	_next_ring = _clock
	_locked = false
	_reeling = false
	_scrap_in.emitting = to == &"Hook_Windup"
	_glow_in.emitting = to == &"Hook_Windup"
	if to == &"Death":
		_burst_apart()


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	if event_name != &"aim_locked":
		return
	_locked = true
	if is_instance_valid(_lane):
		(_lane.material_override as ShaderMaterial).set_shader_parameter(&"color", COLOR_DANGER)
	_flash(_magnet_position(), Color.WHITE, 2.0)


func _on_hook_launched(hook: MagneticChainHook) -> void:
	_show_held(false)
	hook.hook_returned.connect(_on_hook_home)
	hook.tree_exited.connect(_show_held.bind(true))
	var host := winch.get_parent()
	var out := winch.locked_aim_direction
	var muzzle := hook.global_position
	_flash(muzzle, COLOR_CORE, 3.0)
	_field_ring(muzzle, out, 0.25, 1.25, 0.20, COLOR_MAGNET)
	_field_ring(muzzle + out * 0.5, out, 0.2, 0.8, 0.26, COLOR_CORE)
	CentipedeFx.burst(host, muzzle, CentipedeFx.SPARK, COLOR_SPARK, 16, 11.0, 0.3, 0.24, 6.0, out, 26.0)
	CentipedeFx.burst(host, muzzle, CentipedeFx.PUFF, COLOR_DUST, 4, 5.0, 0.4, 0.5, -0.5, out, 40.0)
	CentipedeFx.dust_ring(host, winch.global_position + Vector3(0.0, 0.1, 0.0), 0.8, COLOR_DUST, 10, 2.6)
	_trauma(0.10)


func _on_player_hooked(_target: Node3D) -> void:
	_reeling = true
	_next_tick = _clock
	CentipedeFx.dust_ring(winch.get_parent(), winch.global_position + Vector3(0.0, 0.1, 0.0), 0.8, COLOR_DUST, 8, 2.2)
	_trauma(0.14)


func _on_hook_home() -> void:
	if winch.health.is_dead:
		return
	var at := _magnet_position()
	_flash(at, COLOR_SPARK, 1.8)
	_field_ring(at, _magnet_axis(), 0.25, 0.75, 0.2, COLOR_MAGNET)
	CentipedeFx.burst(winch.get_parent(), at, CentipedeFx.SPARK, COLOR_SPARK, 9, 6.0, 0.28, 0.18, 9.0)


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	var host := winch.get_parent()
	if host == null or winch.health.is_dead:
		return
	var push := Vector3.ZERO
	if hit_data != null:
		push = Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z).normalized()
	var at := winch.global_position + Vector3(0.0, 1.05, 0.0) - push * 0.4
	var bonus := winch.is_jammed
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_JAM if bonus else COLOR_SPARK, 14 if bonus else 9, 8.0, 0.28, 0.2, 9.0, push + Vector3.UP * 0.6, 55.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_OCHRE, 7 if bonus else 4, 5.0, 0.55, 0.18, 14.0, push + Vector3.UP, 50.0)
	if bonus:
		_star(at, COLOR_JAM, 1.7)
	# The whole machine rocks on its bolts.
	var model := winch.model_root
	if _flinch != null:
		_flinch.kill()
	var kick := winch.global_transform.basis.inverse() * push * (0.12 if bonus else 0.07)
	model.position = kick
	_flinch = model.create_tween()
	_flinch.tween_property(model, ^"position", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _burst_apart() -> void:
	var host := winch.get_parent()
	var hull := winch.global_position + Vector3(0.0, 1.1, 0.0)
	_crashed = false
	_star(hull, COLOR_CORE, 2.0)
	CentipedeFx.burst(host, hull, CentipedeFx.SHARD, COLOR_OCHRE, 12, 7.0, 0.8, 0.26, 13.0)
	CentipedeFx.burst(host, hull, CentipedeFx.SPARK, COLOR_SPARK, 14, 9.0, 0.32, 0.22, 8.0)
	CentipedeFx.burst(host, hull, CentipedeFx.PUFF, COLOR_SMOKE, 6, 2.4, 0.8, 0.9, -1.0)
	_trauma(0.12)


## The boom hits the floor.
func _crash() -> void:
	_crashed = true
	var host := winch.get_parent()
	var at := _magnet_position()
	at.y = winch.global_position.y + 0.1
	CentipedeFx.dust_ring(host, at, 0.4, COLOR_DUST, 10, 3.0)
	CentipedeFx.dust_ring(host, winch.global_position + Vector3(0.0, 0.1, 0.0), 0.8, COLOR_DUST, 10, 2.6)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_IRON, 10, 5.5, 0.6, 0.22, 14.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_MAGNET, 10, 7.0, 0.3, 0.2, 9.0)
	_trauma(0.12)


## Ring of the magnetic field, closing in or bursting out around `axis`.
func _field_ring(at: Vector3, axis: Vector3, from: float, to: float, time: float, color: Color) -> void:
	var host := winch.get_parent()
	if host == null:
		return
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.94
		_ring_mesh.outer_radius = 1.0
		_ring_mesh.rings = 24
		_ring_mesh.ring_segments = 4
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color, 0.15 if to < from else 0.9)
	ring.material_override = mat
	# Rings that close in stay with the swinging magnet.
	(host if to > from else _scrap_in).add_child(ring)
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	ring.global_transform = Transform3D(Basis(side, axis, side.cross(axis)), at)
	ring.scale = Vector3.ONE * from
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, ^"scale", Vector3.ONE * to, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if to < from else Tween.EASE_OUT)
	tw.tween_property(mat, ^"albedo_color:a", 0.9 if to < from else 0.0, time)
	tw.chain().tween_callback(ring.queue_free)


func _crackle(magnet: Vector3, thickness: float) -> void:
	CentipedeFx.arc(winch.get_parent(), magnet + _scatter(0.18), magnet + _scatter(0.5), COLOR_CORE, thickness, 0.08)


## Loose particles pulled towards the magnet from all sides.
func _make_inflow(tex: Texture2D, color: Color, amount: int, size: float) -> CPUParticles3D:
	var p := CentipedeFx.make_particles(tex, color, amount, 0.1, 0.42, size, 0.0)
	p.explosiveness = 0.0
	p.lifetime_randomness = 0.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 1.5
	p.spread = 180.0
	p.damping_min = 0.0
	p.damping_max = 0.0
	p.radial_accel_min = -17.0
	p.radial_accel_max = -14.0
	p.local_coords = true
	add_child(p)
	p.emitting = false
	return p


func _show_held(held: bool) -> void:
	for part in _held_parts:
		if is_instance_valid(part):
			part.visible = held


## Middle of the coil, just below the shackle.
func _magnet_position() -> Vector3:
	return get_bone_position(&"Claw") + _magnet_axis() * 0.25


func _magnet_axis() -> Vector3:
	var pose := _skeleton.get_bone_global_pose(_skeleton.find_bone("Claw"))
	return (_skeleton.global_transform.basis * pose.basis.y).normalized()


func _exhaust() -> Vector3:
	return get_bone_position(&"Flap") + Vector3(0.0, 0.08, 0.0)


func _scatter(radius: float) -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * radius


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(winch.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


## Soft light burst with a white-hot middle.
func _flash(at: Vector3, color: Color, size: float) -> void:
	for layer in 2:
		var glow := CentipedeFx.burst(winch.get_parent(), at, CentipedeFx.GLOW, color if layer == 0 else Color.WHITE, 1, 0.01, 0.2, size if layer == 0 else size * 0.45, 0.0)
		glow.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of a glow material, so each winch lights up by itself.
func _own_glow(material_name: String, color: Color) -> StandardMaterial3D:
	var own: StandardMaterial3D = null
	for found in winch.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains(material_name):
				continue
			if own == null:
				own = mat.duplicate() as StandardMaterial3D
				own.emission_enabled = true
				own.emission = color
			mi.set_surface_override_material(i, own)
	return own
