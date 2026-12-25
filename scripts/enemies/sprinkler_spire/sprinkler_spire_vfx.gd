class_name SprinklerSpireVfx
extends Node3D
## Every visual effect of The Sprinkler-Spire, and the turning of its head; holds no gameplay.
## Lime is its water, hot pink the last warning before the spray, orange the open core worth hitting.

const COLOR_LIME := Color("#AEE81E")
const COLOR_DANGER := Color("#FF2A5F")
const COLOR_CORE := Color("#FF7A2A")
const COLOR_BRASS := Color("#FFD79A")
const COLOR_STEAM := Color(0.94, 0.96, 0.88, 0.62)
const COLOR_SOOT := Color(0.13, 0.12, 0.10, 0.8)
const COLOR_GLASS := Color("#DDF7C4")
const COLOR_WET := Color("#7F9440")
const COLOR_WET_DARK := Color("#28301A")
## Faint on purpose: the wet floor does no harm and must not look like an acid pool.
const WET_ALPHA := 0.32
const NOZZLES := 3
const LANE_LENGTH := 7.0
const LANE_WIDTH := 0.62
## Points on the resting model: nozzle mouth, dome top, split seam.
const MUZZLE := Vector3(0.0, 1.25, 0.92)
const DOME_TOP := Vector3(0.0, 1.98, 0.0)
const SEAM := Vector3(0.33, 0.24, 0.37)
const DOME_SLAM_TIME := 1.09
const DEATH_BURST_TIME := 0.34

var spire: SprinklerSpireEnemy
var _skeleton: Skeleton3D
var _glass: MeshInstance3D
var _spin_bone: int = -1
var _dome_bone: int = -1
var _nozzle_bones: PackedInt32Array = []
var _yaw: float = 0.0
var _yaw_speed: float = 0.0
var _tilt := Vector2.ZERO
var _tilt_speed := Vector2.ZERO
var _lime: StandardMaterial3D
var _core: StandardMaterial3D
var _sprays: Array[CPUParticles3D] = []
var _steam: CPUParticles3D
var _lanes: Node3D
var _wet: MeshInstance3D
var _state: StringName = &""
var _time: float = 0.0
var _next_puff: float = 0.0
var _next_drip: float = 0.0
var _cue_done: bool = false
var _shot_flash: float = 0.0


func setup(p_spire: SprinklerSpireEnemy) -> void:
	spire = p_spire
	_skeleton = spire.model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_glass = spire.model_root.find_child("Spire_Glass", true, false) as MeshInstance3D
	_spin_bone = _skeleton.find_bone("Spin")
	_dome_bone = _skeleton.find_bone("Dome")
	for i in range(NOZZLES):
		_nozzle_bones.append(_find_nozzle(i))
		var spray := CentipedeFx.make_particles(CentipedeFx.DROP, COLOR_LIME, 8, 6.5, 0.24, 0.26, 9.0)
		spray.one_shot = true
		spray.local_coords = false
		spray.spread = 17.0
		add_child(spray)
		_sprays.append(spray)
	_steam = CentipedeFx.make_particles(CentipedeFx.PUFF, COLOR_STEAM, 16, 4.6, 0.75, 0.75, -1.5)
	_steam.explosiveness = 0.0
	_steam.local_coords = false
	_steam.spread = 13.0
	add_child(_steam)
	_lime = _own_material("LimeGlow")
	_core = _own_material("CoreGlow")
	spire.state_machine.state_changed.connect(_on_state_changed)
	spire.volley_fired.connect(_on_volley_fired)
	spire.droplet_fired.connect(func(droplet: ToxicDropletProjectile) -> void: SprinklerDropletSkin.attach(droplet, spire.turret_data.nozzle_height))
	spire.health.damaged.connect(_on_damaged)


func _exit_tree() -> void:
	hide_lanes()
	if is_instance_valid(_wet):
		_wet.queue_free()


## Three lanes along the first shots. They fill, and heat from lime to danger pink, until the spray starts.
func show_lanes(base_angle: float, duration: float) -> void:
	hide_lanes()
	var host := spire.get_parent()
	if host == null:
		return
	_lanes = Node3D.new()
	_lanes.name = "SprinklerTelegraphLines"
	host.add_child(_lanes)
	for i in range(NOZZLES):
		var angle := base_angle + TAU * float(i) / float(NOZZLES)
		var dir := Vector3(sin(angle), 0.0, cos(angle))
		var from := spire.global_position + dir * 0.75 + Vector3(0.0, 0.08, 0.0)
		var lane := CentipedeFx.lane(_lanes, PackedVector3Array([from, from + dir * LANE_LENGTH]), LANE_WIDTH, duration, COLOR_LIME)
		var mat := lane.material_override as ShaderMaterial
		var tw := lane.create_tween()
		tw.tween_interval(duration * 0.5)
		tw.tween_method(func(c: Color) -> void: mat.set_shader_parameter(&"color", c), COLOR_LIME, COLOR_DANGER, duration * 0.18)


func hide_lanes() -> void:
	if is_instance_valid(_lanes):
		_lanes.queue_free()
	_lanes = null


func _process(delta: float) -> void:
	if spire == null:
		return
	_time += delta
	_turn_head(delta)
	_rock_body(delta)
	_update_glow(delta)
	match _state:
		&"Spin_Windup":
			_update_windup()
		&"Overheat_Vent":
			_update_vent()
		&"Death":
			_update_death()
		&"Idle":
			if _time >= _next_puff:
				_next_puff = _time + 1.2
				_burst(_on_bone(_dome_bone, DOME_TOP), CentipedeFx.PUFF, Color(COLOR_STEAM, 0.35), 2, 1.1, 0.7, 0.35, -0.8)
	if _state != &"Death" and spire.health.current_health < spire.health.max_health * 0.5 and _time >= _next_drip:
		_next_drip = _time + 0.24
		var out := spire.global_basis * Vector3(SEAM.x, 0.25, SEAM.z)
		_burst(spire.to_global(SEAM), CentipedeFx.DROP, COLOR_LIME, 2, 2.0, 0.35, 0.2, 9.0, out, 16.0)


## The head looks at its target, snaps to the first firing angle, follows the spin, then coasts to rest.
func _turn_head(delta: float) -> void:
	match _state:
		&"Spin_Windup":
			_yaw_speed += (angle_difference(_yaw, spire.current_spin_angle) * 260.0 - _yaw_speed * 19.0) * minf(delta, 0.03)
		&"Spin_FireLoop":
			_yaw_speed = spire.turret_data.spin_speed_rad
			_yaw += angle_difference(_yaw, spire.current_spin_angle) * minf(delta * 20.0, 1.0)
		&"Idle":
			var turn := 0.0
			if spire.sensor.has_valid_target():
				var dir := spire.sensor.get_direction_to_target()
				turn = clampf(angle_difference(_yaw, atan2(dir.x, dir.z)) * 2.0, -1.1, 1.1)
			_yaw_speed = lerpf(_yaw_speed, turn, minf(delta * 4.0, 1.0))
		_:
			_yaw_speed *= exp(-delta * 3.2)
	_yaw = wrapf(_yaw + _yaw_speed * delta, -PI, PI)
	if _spin_bone >= 0:
		var rest := _skeleton.get_bone_rest(_spin_bone).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(_spin_bone, rest * Quaternion(Vector3.UP, _yaw - spire.global_rotation.y))


## Hits rock the whole turret on its springs; it never leaves its place.
func _rock_body(delta: float) -> void:
	var step := minf(delta, 0.03)
	_tilt_speed += (_tilt * -420.0 - _tilt_speed * 13.0) * step
	_tilt += _tilt_speed * step
	spire.model_root.rotation = Vector3(_tilt.y, 0.0, -_tilt.x)


func _update_glow(delta: float) -> void:
	_shot_flash = maxf(_shot_flash - delta * 6.0, 0.0)
	var lime := 0.9 + 0.2 * sin(_time * 2.6)
	var core := 0.6
	match _state:
		&"Spin_Windup":
			var rise := clampf(_time / 0.6, 0.0, 1.0)
			lime = lerpf(0.9, 2.6, rise * rise) + 0.5 * rise * sin(_time * 48.0)
		&"Spin_FireLoop":
			lime = 1.3 + 1.7 * _shot_flash
			core = 1.0 + _time * 0.5
		&"Overheat_Vent":
			lime = 0.35
			core = 2.6 + 0.8 * sin(_time * 16.0)
		&"Death":
			lime = 2.6 if _time < DEATH_BURST_TIME else 0.12
			core = 2.0 if _time < 0.8 else (1.2 if fmod(_time, 0.31) < 0.06 else 0.05)
	var follow := clampf(delta * 20.0, 0.0, 1.0)
	if _lime != null:
		_lime.emission_energy_multiplier = lerpf(_lime.emission_energy_multiplier, lime, follow)
	if _core != null:
		_core.emission_energy_multiplier = lerpf(_core.emission_energy_multiplier, core, follow)


func _update_windup() -> void:
	if not _cue_done and _time >= spire.turret_data.windup_duration - 0.22:
		_cue_done = true
		_star(_on_bone(_dome_bone, DOME_TOP), COLOR_DANGER, 1.9)
		# Crescents running round the foot show which way the streams will turn.
		for i in range(NOZZLES):
			var from := 180.0 - rad_to_deg(spire.current_spin_angle) - 120.0 * float(i)
			CentipedeFx.slash(spire.get_parent(), Transform3D(Basis.IDENTITY, spire.global_position + Vector3(0.0, 0.1, 0.0)), 1.12, 1.42, from, -88.0, COLOR_DANGER, 0.3)
	if _time < _next_puff:
		return
	_next_puff = _time + 0.09
	var angle := randf() * TAU
	var out := Vector3(sin(angle), 0.35, cos(angle))
	_burst(spire.global_position + Vector3(out.x * 0.42, 0.98, out.z * 0.42), CentipedeFx.PUFF, COLOR_STEAM, 2, 3.2, 0.4, 0.42, -0.5, out, 12.0)
	_burst(_muzzle(randi() % NOZZLES), CentipedeFx.DROP, COLOR_LIME, 2, 1.2, 0.4, 0.2, 9.0, Vector3.DOWN, 40.0)


func _update_vent() -> void:
	_steam.global_position = _on_bone(_dome_bone, DOME_TOP)
	if _time >= DOME_SLAM_TIME:
		if not _cue_done:
			_cue_done = true
			_steam.emitting = false
			_dry_floor()
			_burst(spire.global_position + Vector3(0.0, 1.36, 0.0), CentipedeFx.SPARK, COLOR_BRASS, 8, 5.0, 0.25, 0.18, 9.0, Vector3.UP, 90.0)
			CentipedeFx.dust_ring(spire.get_parent(), spire.global_position + Vector3(0.0, 0.1, 0.0), 0.7, Color(COLOR_STEAM, 0.45), 8, 1.4, 0.5, 0.4)
		return
	if _time < _next_puff:
		return
	_next_puff = _time + 0.12
	# Hot steam squeezed out under the lifted dome, and water dribbling from the limp nozzles.
	var angle := _yaw + randf() * TAU
	var out := Vector3(sin(angle), 0.2, cos(angle))
	_burst(spire.global_position + Vector3(out.x * 0.3, 1.45, out.z * 0.3), CentipedeFx.PUFF, COLOR_STEAM.lerp(Color(COLOR_CORE, 0.6), 0.45), 2, 3.0, 0.42, 0.45, -1.0, out, 14.0)
	_burst(_muzzle(randi() % NOZZLES), CentipedeFx.DROP, COLOR_LIME, 2, 0.6, 0.4, 0.2, 10.0, Vector3.DOWN, 25.0)


func _update_death() -> void:
	if not _cue_done and _time >= DEATH_BURST_TIME:
		_cue_done = true
		_burst_open()
	elif _cue_done and _time < 2.4 and _time >= _next_puff:
		_next_puff = _time + 0.2
		_burst(spire.global_position + Vector3(0.0, 0.9, 0.0), CentipedeFx.PUFF, COLOR_SOOT, 1, 1.4, 0.9, 0.55, -1.4, Vector3.UP, 20.0)


## The dome gives way: glass, water and a cough of soot, and the moss gets out as drifting petals.
func _burst_open() -> void:
	var host := spire.get_parent()
	if host == null:
		return
	if _glass != null:
		_glass.visible = false
	var at := spire.global_position + Vector3(0.0, 1.65, 0.0)
	var ground := spire.global_position + Vector3(0.0, 0.08, 0.0)
	_burst(at, CentipedeFx.SHARD, COLOR_GLASS, 9, 7.0, 0.7, 0.24, 14.0)
	_burst(at, CentipedeFx.DROP, COLOR_LIME, 11, 7.5, 0.65, 0.34, 14.0)
	_burst(at, CentipedeFx.PUFF, Color(COLOR_LIME.lerp(Color.WHITE, 0.3), 0.7), 5, 3.4, 0.5, 1.2, -0.5)
	_burst(at, CentipedeFx.SPARK, COLOR_BRASS, 8, 8.0, 0.35, 0.22, 9.0)
	var petals := _burst(at, CentipedeFx.PETAL, Color("#C8F06A"), 7, 2.4, 1.6, 0.22, -0.9)
	petals.damping_min = 1.0
	petals.damping_max = 2.0
	_star(at, Color.WHITE, 1.9)
	CentipedeFx.shockwave(host, ground, 2.3, COLOR_LIME, 0.4, 0.2)
	_dry_floor()
	CentipedeFx.puddle(host, spire.global_position + Vector3(0.0, 0.01, 0.0), 1.45, 3.2, COLOR_WET, COLOR_WET_DARK, 0.45)
	_trauma(0.28)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_time = 0.0
	_next_puff = 0.0
	_next_drip = 0.0
	_cue_done = false
	_steam.emitting = to == &"Overheat_Vent"
	match to:
		&"Spin_FireLoop":
			_wet_floor()
		&"Overheat_Vent":
			var top := _on_bone(_dome_bone, DOME_TOP)
			_burst(top, CentipedeFx.PUFF, COLOR_STEAM, 9, 7.5, 0.6, 1.1, -1.0, Vector3.UP, 16.0)
			_burst(spire.global_position + Vector3(0.0, 1.4, 0.0), CentipedeFx.SPARK, COLOR_CORE, 10, 6.0, 0.3, 0.2, 9.0, Vector3.UP, 85.0)
			CentipedeFx.dust_ring(spire.get_parent(), spire.global_position + Vector3(0.0, 0.12, 0.0), 0.6, Color(COLOR_STEAM, 0.5), 10, 2.4, 0.8, 0.5)
			_trauma(0.1)
		&"Idle", &"Hit_React":
			_dry_floor()


## The first volley comes in the same frame as the state, so the head is put on its angle here.
func _on_volley_fired() -> void:
	_shot_flash = 1.0
	for i in range(NOZZLES):
		var angle := spire.current_spin_angle + TAU * float(i) / float(NOZZLES)
		var dir := Vector3(sin(angle), 0.0, cos(angle))
		var at := spire.global_position + dir * MUZZLE.z + Vector3(0.0, spire.turret_data.nozzle_height, 0.0)
		_sprays[i].global_position = at
		_sprays[i].direction = dir + Vector3(0.0, 0.12, 0.0)
		_sprays[i].restart()
		var flash := _burst(at, CentipedeFx.GLOW, Color(COLOR_LIME, 0.8), 1, 0.01, 0.12, 0.85, 0.0)
		flash.scale_amount_min = 1.0


func _on_damaged(_amount: float, hit: HitData) -> void:
	var push := Vector3.ZERO if hit == null else hit.knockback_direction
	push = Vector3(push.x, 0.0, push.z).normalized()
	var heavy := hit != null and hit.is_heavy()
	var at := spire.global_position + Vector3(0.0, 1.05, 0.0) - push * 0.45
	var open := spire.is_overheated
	_burst(at, CentipedeFx.SPARK, COLOR_CORE if open else COLOR_BRASS, 12 if heavy or open else 7, 7.5, 0.28, 0.2, 10.0, Vector3.UP - push, 55.0)
	_burst(at, CentipedeFx.DROP, COLOR_LIME, 8 if heavy else 5, 4.5, 0.45, 0.26, 13.0, Vector3.UP - push * 0.7, 45.0)
	if open:
		_star(spire.global_position + Vector3(0.0, 1.45, 0.0), COLOR_CORE, 1.7)
	_tilt_speed += Vector2(push.x, push.z) * (3.6 if heavy else 2.2)


func _wet_floor() -> void:
	if is_instance_valid(_wet):
		_wet.queue_free()
	_wet = CentipedeFx.puddle(spire.get_parent(), spire.global_position, 1.3, 0.0, COLOR_WET, COLOR_WET_DARK, WET_ALPHA)


func _dry_floor() -> void:
	if is_instance_valid(_wet):
		var tw := _wet.create_tween()
		CentipedeFx.tween_param(tw, _wet.material_override as ShaderMaterial, &"alpha", WET_ALPHA, 0.0, 0.9)
		tw.tween_callback(_wet.queue_free)
	_wet = null


func _burst(at: Vector3, tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, dir: Vector3 = Vector3.UP, spread: float = 75.0) -> CPUParticles3D:
	return CentipedeFx.burst(spire.get_parent(), at, tex, color, amount, speed, life, size, gravity, dir, spread)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := _burst(at, CentipedeFx.STAR, color, 1, 0.01, 0.2, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


func _muzzle(index: int) -> Vector3:
	return _on_bone(_nozzle_bones[index], MUZZLE.rotated(Vector3.UP, TAU * float(index) / float(NOZZLES)))


## Where a point of the resting model is now that `bone` has moved.
func _on_bone(bone: int, rest_point: Vector3) -> Vector3:
	if bone < 0:
		return spire.global_position + rest_point
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(bone) * (_skeleton.get_bone_global_rest(bone).affine_inverse() * rest_point))


## The importer turns the dots of bone names into underscores.
func _find_nozzle(index: int) -> int:
	return maxi(_skeleton.find_bone("Noz_%d" % index), _skeleton.find_bone("Noz.%d" % index))


## Own copy of a glow material, so each spire glows by itself.
func _own_material(part: String) -> StandardMaterial3D:
	var own: StandardMaterial3D = null
	for found in spire.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains(part):
				continue
			if own == null:
				own = mat.duplicate() as StandardMaterial3D
			mi.set_surface_override_material(i, own)
	return own
