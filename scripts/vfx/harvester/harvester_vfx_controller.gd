class_name HarvesterVfxController
extends Node3D
## All visual effects for B1 — The Harvester. Listens to the boss's state machine and signals and
## plays a timed cue list per state, so gameplay states stay free of VFX code. It also drives the
## tracks and wheels from the boss's real ground speed.

const TRACK_SHADER := preload("res://assets/vfx/harvester/shaders/hv_track_belt.gdshader")
const JET_SHADER := preload("res://assets/vfx/harvester/shaders/hv_flame_jet.gdshader")
const INTAKE_SHADER := preload("res://assets/vfx/harvester/shaders/hv_intake.gdshader")

const DANGER := HarvesterFx.DANGER
const FIRE := HarvesterFx.FIRE
const HOT := HarvesterFx.HOT
const SOOT := HarvesterFx.SOOT
const SMOKE := HarvesterFx.SMOKE
const DUST := HarvesterFx.DUST
const AMBER := Color("#FF9E2C")
const CRIMSON_PAINT := Color("#B3261E")
const IRON := Color("#4A4644")
const STEAM := Color(0.95, 0.93, 0.90, 0.80)
const COOLANT := Color("#5CE1E6")
const LEAF := Color("#52D273")
const PETAL := Color("#FFE58A")

## Clip lengths that the cue times below were authored against.
const INTRO_CLIP := 2.60
const TRANSITION_CLIP := 1.80
const DEATH_CLIP := 3.00
const TREAD_OFFSET := 1.05
const WHEEL_RADIUS := 0.26
const LANE_WIDTH := 2.9
const INTAKE_RADIUS := 8.0
const BONE_FIST := "Fist_L"
const BONE_CLAW := "Crane_Claw"
const CHIMNEYS: Array[String] = ["Chimney_L", "Chimney_R"]
const PART_BONES: Dictionary[StringName, String] = {
	HarvesterBoss.PART_POD: "Missile_Pod", HarvesterBoss.PART_CRANE: "Arm_R", HarvesterBoss.PART_BOILER: "Boiler",
}

var _boss: HarvesterBoss = null
var _data: HarvesterBossData = null
var _skeleton: Skeleton3D = null
var _state: StringName = &""
var _elapsed: float = 0.0
var _cues: Array[Dictionary] = []
var _tick: float = 0.0
## Floor warning of the current attack; removed if the attack is interrupted.
var _warning: Node3D = null

var _track_materials: Array[Array] = [[], []]
var _track_phase: Array[float] = [0.0, 0.0]
var _wheel_bones: Array[Array] = [[], []]
var _last_position: Vector3 = Vector3.ZERO
var _last_yaw: float = 0.0

var _furnace_material: ShaderMaterial = null
var _heat: float = 0.12
var _heat_target: float = 0.12
var _eyes_material: StandardMaterial3D = null
var _chimney_smoke: Array[CPUParticles3D] = []
var _steam: Array[CPUParticles3D] = []
var _track_dust: Array[CPUParticles3D] = []
var _part_leaks: Dictionary[StringName, CPUParticles3D] = {}
var _jet: Node3D = null
var _jet_materials: Array[ShaderMaterial] = []
var _jet_power: float = 0.0
var _jet_smoke: CPUParticles3D = null
var _intake: MeshInstance3D = null
var _intake_debris: CPUParticles3D = null
var _intake_power: float = 0.0
var _stars: Node3D = null
var _flash_light: OmniLight3D = null
var _furnace_light: OmniLight3D = null
var _flash_decay: float = 8.0


func setup(boss: HarvesterBoss) -> void:
	_boss = boss
	_data = boss.boss_data
	_last_position = boss.global_position
	_last_yaw = boss.global_rotation.y
	var found := boss.model_root.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		_skeleton = found[0] as Skeleton3D

	_setup_materials()
	_setup_tracks()
	_build_persistent_nodes()
	boss.state_machine.state_changed.connect(_on_state_changed)
	boss.part_broken.connect(_on_part_broken)
	boss.part_damaged.connect(_on_part_damaged)
	boss.frenzy_started.connect(_on_frenzy_started)
	boss.furnace_choked.connect(_on_furnace_choked)
	boss.missile_launched.connect(_on_missile_launched)
	boss.slag_launched.connect(_on_slag_launched)
	boss.shock_ring_released.connect(func() -> void: _shake(0.25))
	boss.health.damaged.connect(_on_damaged)
	if DisplayServer.get_name() != "headless":
		_prewarm.call_deferred()


func is_intake_active() -> bool:
	return _intake_debris != null and _intake_debris.emitting


# --- Set-up -----------------------------------------------------------------

func _setup_materials() -> void:
	_furnace_material = ShaderMaterial.new()
	_furnace_material.shader = HarvesterFx.LAVA_SHADER
	_furnace_material.set_shader_parameter(&"heat", _heat)
	var core := _boss.model_root.find_child("Furnace_Core", true, false) as MeshInstance3D
	if core != null:
		core.material_override = _furnace_material
	var eyes := _boss.model_root.find_child("Eyes", true, false) as MeshInstance3D
	if eyes != null:
		for i in range(eyes.mesh.get_surface_count()):
			var source := eyes.mesh.surface_get_material(i) as StandardMaterial3D
			if source != null and source.resource_name.contains("Amber"):
				_eyes_material = source.duplicate() as StandardMaterial3D
				eyes.set_surface_override_material(i, _eyes_material)


func _setup_tracks() -> void:
	# The model is turned to face -Z, so its left side is at +X.
	for side in range(2):
		var suffix := "L" if side == 0 else "R"
		var track := _boss.model_root.find_child("Track_" + suffix, true, false) as MeshInstance3D
		if track != null:
			for i in range(track.mesh.get_surface_count()):
				var source := track.mesh.surface_get_material(i) as StandardMaterial3D
				var mat := ShaderMaterial.new()
				mat.shader = TRACK_SHADER
				if source != null:
					mat.set_shader_parameter(&"albedo_tex", source.albedo_texture)
					mat.set_shader_parameter(&"roughness", source.roughness)
					mat.set_shader_parameter(&"metallic", source.metallic)
				track.set_surface_override_material(i, mat)
				_track_materials[side].append(mat)
		for i in range(5):
			var bone := _skeleton.find_bone("Wheel_%s_%d" % [suffix, i]) if _skeleton != null else -1
			if bone >= 0:
				_wheel_bones[side].append(bone)


func _build_persistent_nodes() -> void:
	for i in range(2):
		_chimney_smoke.append(_emitter(CentipedeFx.PUFF, SMOKE, 12, 1.5, 1.2, 0.75, -1.4, 18.0))
		_steam.append(_emitter(CentipedeFx.PUFF, STEAM, 20, 5.0, 0.7, 0.95, -1.8, 20.0))
		_track_dust.append(_emitter(CentipedeFx.PUFF, DUST, 14, 0.9, 0.6, 0.62, -0.5, 40.0))
		_chimney_smoke[i].emitting = true

	_jet = Node3D.new()
	_jet.position = HarvesterBoss.FURNACE_MOUTH
	_jet.visible = false
	add_child(_jet)
	for i in range(3):
		var mat := ShaderMaterial.new()
		mat.shader = JET_SHADER
		mat.set_shader_parameter(&"layer", float(i))
		_jet_materials.append(mat)
		var sheet := MeshInstance3D.new()
		sheet.mesh = _build_jet_mesh()
		sheet.material_override = mat
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.rotation = Vector3(0.0, 0.0, deg_to_rad([0.0, 55.0, -55.0][i]))
		_jet.add_child(sheet)
	_jet_smoke = _emitter(CentipedeFx.PUFF, FIRE, 34, 13.0, 0.5, 1.0, -1.0, 13.0)
	_jet_smoke.damping_min = 0.0
	_jet_smoke.damping_max = 3.0

	_intake = CentipedeFx.ground_quad(self, _boss.global_position + Vector3(0.0, 0.07, 0.0), INTAKE_RADIUS, INTAKE_SHADER)
	_intake.visible = false
	_intake_debris = CentipedeFx.make_particles(CentipedeFx.SHARD, IRON, 34, 0.4, 0.95, 0.30, 0.0)
	_intake_debris.explosiveness = 0.0
	_intake_debris.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_intake_debris.emission_ring_axis = Vector3.UP
	_intake_debris.emission_ring_radius = 7.0
	_intake_debris.emission_ring_inner_radius = 4.5
	_intake_debris.emission_ring_height = 0.8
	_intake_debris.radial_accel_min = -20.0
	_intake_debris.radial_accel_max = -14.0
	_intake_debris.tangential_accel_min = 3.0
	_intake_debris.tangential_accel_max = 6.0
	_intake_debris.position = Vector3(0.0, 0.7, 0.0)
	add_child(_intake_debris)

	_stars = Node3D.new()
	_stars.top_level = true
	_stars.visible = false
	add_child(_stars)
	var star_mat := CentipedeFx.particle_material(CentipedeFx.STAR).duplicate() as StandardMaterial3D
	star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	star_mat.vertex_color_use_as_albedo = false
	star_mat.albedo_color = Color("#FFE14D")
	for i in range(5):
		var star := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.8
		quad.material = star_mat
		star.mesh = quad
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * float(i) / 5.0
		star.position = Vector3(cos(a), 0.0, sin(a)) * 1.35
		_stars.add_child(star)

	_flash_light = _light(8.0)
	_flash_light.top_level = true
	_furnace_light = _light(5.0)
	_furnace_light.light_color = FIRE
	_furnace_light.position = HarvesterBoss.FURNACE_MOUTH + Vector3(0.0, 0.0, -0.5)


func _light(reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.omni_range = reach
	light.light_energy = 0.0
	light.visible = false
	add_child(light)
	return light


func _emitter(tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, spread: float) -> CPUParticles3D:
	var p := CentipedeFx.make_particles(tex, color, amount, speed, life, size, gravity)
	p.explosiveness = 0.0
	p.local_coords = false
	p.top_level = true
	p.spread = spread
	add_child(p)
	return p


## Flat fan along -Z as wide as the damaging cone; UV.x runs away from the furnace.
func _build_jet_mesh() -> ImmediateMesh:
	var im := ImmediateMesh.new()
	var reach := _data.flame_range + HarvesterBoss.FURNACE_MOUTH.z
	var spread := tan(deg_to_rad(_data.flame_half_angle))
	const STEPS := 12
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(STEPS + 1):
		var f := float(i) / float(STEPS)
		var half := lerpf(0.42, reach * spread + 0.35, f)
		im.surface_set_uv(Vector2(f, 0.0))
		im.surface_add_vertex(Vector3(-half, 0.0, -reach * f))
		im.surface_set_uv(Vector2(f, 1.0))
		im.surface_add_vertex(Vector3(half, 0.0, -reach * f))
	im.surface_end()
	return im


## Draws each effect once at a near-invisible size so its shader compiles before the first attack.
func _prewarm() -> void:
	if not is_inside_tree() or _host() == null:
		return
	var host := _host() as Node3D
	var at := _boss.global_position + Vector3(0.0, 0.5, 0.0)
	var here := Transform3D(Basis.IDENTITY, at)
	CentipedeFx.shockwave(host, at, 0.01, FIRE, 0.2)
	CentipedeFx.column(host, at, 0.01, 0.01, 0.01, FIRE, 0.0, 0.2)
	CentipedeFx.slash(host, here, 0.005, 0.01, 0.0, 90.0, AMBER, 0.2)
	CentipedeFx.lane(host, PackedVector3Array([at, at + Vector3(0.0, 0.0, 0.02)]), 0.01, 0.2, DANGER)
	CentipedeFx.free_after(CentipedeFx.telegraph(host, at, 0.01, 0.2, DANGER), 0.2)
	CentipedeFx.free_after(HarvesterFx.sector(host, here, 0.01, 60.0, 0.2, 0.0), 0.2)
	CentipedeFx.free_after(CentipedeFx.ground_quad(host, at, 0.01, HarvesterFx.POOL_SHADER), 0.2)
	CentipedeFx.free_after(CentipedeFx.ground_quad(host, at, 0.01, JET_SHADER), 0.2)
	CentipedeFx.free_after(CentipedeFx.ground_quad(host, at, 0.01, INTAKE_SHADER), 0.2)
	CentipedeFx.free_after(CentipedeFx.ground_quad(host, at, 0.01, HeatedGrateHazard.GRATE_SHADER), 0.2)
	CentipedeFx.free_after(CentipedeFx.ground_quad(host, at, 0.01, ShockRingHazard.RING_SHADER), 0.2)
	for tex: Texture2D in [CentipedeFx.PUFF, CentipedeFx.GLOW, CentipedeFx.SPARK, CentipedeFx.SHARD, CentipedeFx.PETAL, CentipedeFx.DROP]:
		CentipedeFx.burst(host, at, tex, Color.WHITE, 1, 0.01, 0.2, 0.01, 0.0)


# --- Per-frame --------------------------------------------------------------

func _process(delta: float) -> void:
	if _boss == null:
		return
	if _flash_light.visible:
		_flash_light.light_energy = maxf(_flash_light.light_energy - _flash_decay * delta, 0.0)
		_flash_light.visible = _flash_light.light_energy > 0.0

	_heat = move_toward(_heat, _heat_target, delta * 1.6)
	_furnace_material.set_shader_parameter(&"heat", _heat)
	_furnace_light.light_energy = maxf(_heat - 0.3, 0.0) * 3.2
	_furnace_light.visible = _furnace_light.light_energy > 0.01

	for i in range(2):
		_chimney_smoke[i].global_position = _boss.get_bone_position(CHIMNEYS[i]) + Vector3(0.0, 0.95, 0.0)
	if _stars.visible:
		_stars.global_position = _boss.get_bone_position("Trapped_Plant") + Vector3(0.0, 1.35, 0.0)
		_stars.rotation.y += delta * 4.2
	for part: StringName in _part_leaks:
		_part_leaks[part].global_position = _boss.get_bone_position(PART_BONES[part])

	_update_jet(delta)
	_intake_power = move_toward(_intake_power, 1.0 if _state == &"P2_VacuumPull_Loop" else 0.0, delta * 4.0)
	_intake.visible = _intake_power > 0.0
	(_intake.material_override as ShaderMaterial).set_shader_parameter(&"power", _intake_power)


func _update_jet(delta: float) -> void:
	_jet_power = move_toward(_jet_power, 1.0 if _boss.flame_burning else 0.0, delta * 6.0)
	_jet.visible = _jet_power > 0.0
	_jet_smoke.emitting = _boss.flame_burning
	if not _jet.visible:
		return
	# Pillars stop the fire, so the jet is drawn only as far as it reaches.
	var forward := -_boss.global_basis.z
	var full := _data.flame_range + HarvesterBoss.FURNACE_MOUTH.z
	var free := _boss.get_clear_distance(forward, _data.flame_range) + HarvesterBoss.FURNACE_MOUTH.z
	for mat in _jet_materials:
		mat.set_shader_parameter(&"power", _jet_power)
		mat.set_shader_parameter(&"reach", clampf(free / full, 0.1, 1.0))
	_jet_smoke.global_position = _jet.global_position
	_jet_smoke.direction = forward
	_jet_smoke.lifetime = maxf(0.5 * free / full, 0.1)


func _physics_process(delta: float) -> void:
	if _boss == null:
		return
	_update_treads(delta)
	_elapsed += delta
	while not _cues.is_empty() and float(_cues[0]["t"]) <= _elapsed:
		var cue: Dictionary = _cues.pop_front()
		(cue["fn"] as Callable).call()

	_tick -= delta
	if _tick > 0.0:
		return
	match _state:
		&"Tread_Charge":
			if _boss.ram_hitbox.is_active():
				_tick = 0.05
				for side: float in [-1.0, 1.0]:
					var at := _boss.to_global(Vector3(side * TREAD_OFFSET, 0.12, 1.0))
					CentipedeFx.burst(_host(), at, CentipedeFx.SPARK, HOT, 4, 7.0, 0.28, 0.32, 8.0, _boss.global_basis.z + Vector3.UP * 0.5, 25.0)
				CentipedeFx.burst(_host(), _boss.to_global(Vector3(0.0, 0.5, -1.7)), CentipedeFx.PUFF, DUST, 3, 3.0, 0.4, 0.8, -1.0, Vector3.UP, 80.0)
		&"P1_CraneSweep_Slash", &"P1_CraneSweep_Reverse":
			if _boss.crane_sweep_hitbox.is_active():
				_tick = 0.03
				CentipedeFx.burst(_host(), HarvesterFx.ground(_boss.get_bone_position(BONE_CLAW), 0.12), CentipedeFx.SPARK, HOT, 5, 6.0, 0.28, 0.32, 12.0)
		&"Stagger_Overheat", &"Wall_Crash":
			_tick = 0.22
			var body := _boss.to_global(Vector3(randf_range(-1.0, 1.0), randf_range(1.0, 2.4), randf_range(-0.9, 0.6)))
			CentipedeFx.burst(_host(), body, CentipedeFx.SPARK, HOT, 6, 5.0, 0.26, 0.3, 12.0)
			CentipedeFx.burst(_host(), body, CentipedeFx.PUFF, SOOT, 2, 1.6, 0.9, 0.9, -2.4)
		&"P2_VacuumPull_Loop":
			_tick = 0.12
			CentipedeFx.burst(_host(), _boss.to_global(HarvesterBoss.FURNACE_MOUTH), CentipedeFx.PUFF, FIRE, 2, 1.4, 0.3, 0.6, -2.0)


## Tracks and wheels turn at the real ground speed of their side, so turning on the spot
## counter-rotates them.
func _update_treads(delta: float) -> void:
	var moved := _boss.global_position - _last_position
	var forward := moved.dot(-_boss.global_basis.z)
	var turned := wrapf(_boss.global_rotation.y - _last_yaw, -PI, PI)
	_last_position = _boss.global_position
	_last_yaw = _boss.global_rotation.y
	var revving := _state == &"Tread_Charge" and not _boss.ram_hitbox.is_active()
	for side in range(2):
		var x := TREAD_OFFSET if side == 0 else -TREAD_OFFSET
		var travel := forward + turned * x
		if revving:
			travel += 5.0 * delta
		_track_phase[side] = fposmod(_track_phase[side] + travel, 1000.0)
		for mat: ShaderMaterial in _track_materials[side]:
			mat.set_shader_parameter(&"phase", _track_phase[side])
		var spin := Quaternion(Vector3.RIGHT, fposmod(_track_phase[side] / WHEEL_RADIUS, TAU))
		for bone: int in _wheel_bones[side]:
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * spin)
		_track_dust[side].global_position = _boss.to_global(Vector3(x, 0.12, 1.1))
		_track_dust[side].emitting = absf(travel) / delta > 0.9 and not _boss.health.is_dead


# --- State cues -------------------------------------------------------------

func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_elapsed = 0.0
	_tick = 0.0
	_cues.clear()
	_clear_warning()
	_stars.visible = to == &"Stagger_Overheat" or to == &"Wall_Crash"
	_intake_debris.emitting = to == &"P2_VacuumPull_Loop"
	_set_steam(to == &"Vent_Winded" or to == &"Stagger_Overheat")
	_heat_target = _heat_for(to)
	match to:
		&"Intro_Awaken": _cue_intro()
		&"P1_CraneSweep_Windup": _cue_crane_windup()
		&"P1_CraneSweep_Slash": _cue_crane_slash(-1.0, 0.0)
		&"P1_CraneSweep_Reverse": _cue_crane_reverse()
		&"P1_CrusherSlam": _cue_crusher()
		&"Tread_Charge": _cue_charge()
		&"Wall_Crash": _cue_crash()
		&"P2_Transition_OpenFurnace": _cue_open_furnace()
		&"P2_FurnaceSlam_Close": _cue_furnace_slam()
		&"P2_FlameSweep": _cue_flame_sweep()
		&"Vent_Winded": _cue_vent()
		&"Stagger_Overheat": _cue_stagger()
		&"Death_PlantLiberation": _cue_death()
	_cues.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["t"] < b["t"])


func _at(t: float, fn: Callable) -> void:
	_cues.append({"t": t, "fn": fn})


func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null


func _heat_for(state: StringName) -> float:
	var base: float = [0.18, 0.42, 0.60][_boss.current_phase - 1]
	match state:
		&"Intro_Awaken", &"Death_PlantLiberation":
			return 0.0
		&"P2_VacuumPull_Loop", &"P2_FlameSweep", &"P2_Transition_OpenFurnace":
			return 0.95
		&"Vent_Winded":
			return base * 0.5
		&"Stagger_Overheat":
			return 0.8
	return base


func _set_steam(active: bool) -> void:
	for i in range(2):
		var side := 1.0 if i == 0 else -1.0
		_steam[i].global_position = _boss.to_global(Vector3(side * 0.95, 1.5, 0.5))
		_steam[i].direction = _boss.global_basis * Vector3(side, 0.55, 0.2)
		_steam[i].emitting = active


func _cue_intro() -> void:
	var k := _data.intro_duration / INTRO_CLIP
	for t: float in [0.60, 0.85]:
		_at(t * k, func() -> void:
			_heat = 0.7
			CentipedeFx.burst(_host(), _boss.to_global(HarvesterBoss.FURNACE_MOUTH), CentipedeFx.PUFF, SOOT, 6, 3.0, 0.7, 0.8, -1.5, -_boss.global_basis.z, 35.0)
			CentipedeFx.burst(_host(), _boss.to_global(HarvesterBoss.FURNACE_MOUTH), CentipedeFx.SPARK, HOT, 8, 6.0, 0.3, 0.3, 10.0, -_boss.global_basis.z, 40.0)
			_shake(0.12)
		)
	_at(1.70 * k, func() -> void:
		for x: float in [-1.0, 1.0]:
			_ground_impact(_boss.to_global(Vector3(x, 0.0, -2.0)), 2.2)
		_shake(0.55)
	)
	_at(2.05 * k, func() -> void:
		_heat = 1.0
		_chimney_blast(1.0)
		CentipedeFx.shockwave(_host(), HarvesterFx.ground(_boss.global_position), 6.5, FIRE, 0.5)
		_flash(_boss.global_position + Vector3(0.0, 2.0, -1.5), FIRE, 6.0, 8.0)
		_shake(0.4)
	)


func _cue_crane_windup() -> void:
	_warning = HarvesterFx.sector(_boss, _floor_transform(), _data.crane_sweep_radius, _data.crane_sweep_arc_degrees * 0.5,
		_boss.attack_windup + _data.crane_sweep_hitbox_start, -1.0)
	_at(_boss.attack_windup * 0.6, func() -> void:
		CentipedeFx.burst(_host(), _boss.get_bone_position(BONE_CLAW), CentipedeFx.GLOW, HOT, 1, 0.01, 0.28, 2.2, 0.0)
	)


## `side` is where the claw starts: -1 the crane's own side, 1 the far side.
func _cue_crane_slash(side: float, strike_at: float) -> void:
	_at(strike_at + 0.05, func() -> void:
		_clear_warning()
		var arc := _data.crane_sweep_arc_degrees
		var xform := _boss.global_transform.translated(Vector3(0.0, 0.75, 0.0))
		CentipedeFx.slash(_host(), xform, 1.7, _data.crane_sweep_radius, side * arc * 0.5, -side * arc, AMBER, 0.24, 0.35)
		xform = xform.translated(Vector3(0.0, -0.4, 0.0))
		CentipedeFx.slash(_host(), xform, 2.6, _data.crane_sweep_radius * 0.96, side * arc * 0.5, -side * arc, FIRE, 0.30, 0.1)
		CentipedeFx.dust_ring(_host(), HarvesterFx.ground(_boss.global_position, 0.15), 3.0, DUST, 14, 1.6)
		_shake(0.28)
	)


func _cue_crane_reverse() -> void:
	_warning = HarvesterFx.sector(_boss, _floor_transform(), _data.crane_sweep_radius, _data.crane_sweep_arc_degrees * 0.5, _boss.attack_windup, 1.0)
	_cue_crane_slash(1.0, _boss.attack_windup)


func _cue_crusher() -> void:
	var at := _boss.to_global(HarvesterBoss.CRUSHER_IMPACT)
	_warning = CentipedeFx.telegraph(_boss, HarvesterFx.ground(at), _data.crusher_slam_radius, _boss.attack_windup, DANGER)
	_at(_boss.attack_windup, func() -> void:
		_clear_warning()
		_ground_impact(_boss.to_global(HarvesterBoss.CRUSHER_IMPACT), _data.crusher_slam_radius)
		_flash(_boss.get_bone_position(BONE_FIST), AMBER, 4.0, 12.0)
		_shake(0.5)
	)


func _cue_charge() -> void:
	_chimney_blast(0.6)
	_at(0.2, func() -> void:
		for side: float in [-1.0, 1.0]:
			CentipedeFx.burst(_host(), _boss.to_global(Vector3(side * TREAD_OFFSET, 0.2, 1.2)), CentipedeFx.PUFF, DUST, 8, 4.0, 0.6, 0.9, -0.8, _boss.global_basis.z + Vector3.UP * 0.4, 30.0)
	)


## Called by the charge once its direction is locked; follow-up charges call it again.
func show_charge_lane(duration: float) -> void:
	_clear_warning()
	var from := HarvesterFx.ground(_boss.global_position, 0.055)
	var length := _boss.get_clear_distance(_boss.charge_direction, _boss.charge_length + HarvesterBoss.RAM_REACH)
	_warning = CentipedeFx.lane(_host(), PackedVector3Array([from, from + _boss.charge_direction * length]), LANE_WIDTH, duration, DANGER)
	_flash(_boss.to_global(Vector3(0.0, 1.4, -1.6)), FIRE, 3.0, 8.0)


func _cue_crash() -> void:
	var at := _boss.to_global(Vector3(0.0, 0.9, -1.8))
	HarvesterFx.explosion(_host(), at, 1.1)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, IRON, 16, 9.0, 0.8, 0.38, 18.0)
	CentipedeFx.dust_ring(_host(), HarvesterFx.ground(at, 0.15), 1.6, DUST, 18, 2.4, 1.1)
	_flash(at, HOT, 5.0, 10.0)
	_shake(0.75)


## Warning fan of the flame sweep; fixed in the world because the boss turns across it.
func _cue_flame_sweep() -> void:
	var duration := _data.flame_windup
	var xform := Transform3D(Basis(Vector3.UP, _boss.flame_center_yaw), HarvesterFx.ground(_boss.global_position))
	_warning = HarvesterFx.sector(_host() as Node3D, xform, _data.flame_range, _data.flame_sweep_degrees * 0.5 + _data.flame_half_angle, duration, 0.0)
	var fan := _warning
	var mat := (fan as MeshInstance3D).material_override as ShaderMaterial
	var tw := fan.create_tween()
	tw.tween_interval(duration)
	CentipedeFx.tween_param(tw, mat, &"alpha", 1.0, 0.45, 0.25)


func _cue_open_furnace() -> void:
	var k := _data.phase2_transition_duration / TRANSITION_CLIP
	_at(0.92 * k, func() -> void:
		var mouth := _boss.to_global(HarvesterBoss.FURNACE_MOUTH)
		HarvesterFx.explosion(_host(), mouth, 2.0)
		_chimney_blast(1.4)
		CentipedeFx.shockwave(_host(), HarvesterFx.ground(_boss.global_position), _data.phase2_pushback_radius, HOT, 0.5)
		CentipedeFx.dust_ring(_host(), HarvesterFx.ground(_boss.global_position, 0.15), 2.4, DUST, 26, 3.4, 1.2, 0.8)
		_flash(mouth, HOT, 9.0, 8.0)
		_shake(0.8)
	)


func _cue_furnace_slam() -> void:
	_warning = CentipedeFx.telegraph(_boss, HarvesterFx.ground(_boss.global_position), _data.furnace_slam_radius, _boss.attack_windup, DANGER)
	_at(_boss.attack_windup, func() -> void:
		_clear_warning()
		var center := HarvesterFx.ground(_boss.global_position)
		CentipedeFx.shockwave(_host(), center, _data.furnace_slam_radius * 1.15, FIRE, 0.42, 0.34)
		CentipedeFx.shockwave(_host(), center, _data.furnace_slam_radius * 0.8, HOT, 0.30)
		for i in range(10):
			var a := TAU * float(i) / 10.0
			var dir := Vector3(cos(a), 0.0, sin(a))
			CentipedeFx.burst(_host(), center + dir * 1.8 + Vector3(0.0, 0.5, 0.0), CentipedeFx.PUFF, FIRE if i % 2 == 0 else HOT, 4, 7.0, 0.42, 1.1, -2.0, dir + Vector3.UP * 0.25, 18.0)
		CentipedeFx.burst(_host(), center + Vector3(0.0, 0.8, 0.0), CentipedeFx.SPARK, HOT, 24, 11.0, 0.4, 0.4, 12.0)
		CentipedeFx.dust_ring(_host(), center + Vector3(0.0, 0.1, 0.0), 3.4, SOOT, 20, 2.0, 1.0, 0.9)
		_flash(center + Vector3(0.0, 1.2, 0.0), FIRE, 8.0, 9.0)
		_shake(0.65)
	)


func _cue_vent() -> void:
	_chimney_blast(0.0)
	CentipedeFx.burst(_host(), _boss.to_global(HarvesterBoss.FURNACE_MOUTH), CentipedeFx.PUFF, STEAM, 8, 3.4, 0.8, 1.0, -1.6, -_boss.global_basis.z, 40.0)


func _cue_stagger() -> void:
	HarvesterFx.explosion(_host(), _boss.to_global(Vector3(0.0, 1.5, -1.0)), 1.3)
	_flash(_boss.global_position + Vector3(0.0, 2.0, -1.0), HOT, 5.0, 10.0)
	_shake(0.45)
	_at(0.42, func() -> void:
		CentipedeFx.dust_ring(_host(), HarvesterFx.ground(_boss.global_position, 0.15), 1.6, DUST, 16, 1.8)
		_shake(0.3)
	)


func _cue_death() -> void:
	var k := _data.death_liberation_duration / DEATH_CLIP
	for leak: CPUParticles3D in _part_leaks.values():
		leak.emitting = false
	var i := 0
	for t: float in [0.04, 0.34, 0.56, 0.80]:
		var spot: Vector3 = [Vector3(0.0, 1.3, -1.2), Vector3(1.2, 2.2, 0.0), Vector3(-1.2, 1.8, 0.0), Vector3(0.0, 1.6, 1.0)][i]
		i += 1
		_at(t * k, func() -> void:
			HarvesterFx.explosion(_host(), _boss.to_global(spot), 1.5)
			CentipedeFx.burst(_host(), _boss.to_global(spot), CentipedeFx.SHARD, CRIMSON_PAINT, 8, 8.0, 0.9, 0.36, 16.0)
			_flash(_boss.to_global(spot), HOT, 6.0, 12.0)
			_shake(0.45)
		)
	_at(1.16 * k, func() -> void:
		_ground_impact(_boss.global_position, 3.2)
		for smoke in _chimney_smoke:
			smoke.emitting = false
		if _eyes_material != null:
			create_tween().tween_property(_eyes_material, ^"emission_energy_multiplier", 0.0, 0.5)
			create_tween().tween_property(_eyes_material, ^"albedo_color", Color("#2A2018"), 0.5)
		_shake(0.7)
	)
	_at(1.95 * k, func() -> void:
		var dome := _boss.get_bone_position("Trapped_Plant")
		var fluid := _boss.model_root.find_child("Dome_Fluid", true, false) as Node3D
		if fluid != null:
			fluid.visible = false
		CentipedeFx.burst(_host(), dome + Vector3(0.0, 0.5, 0.0), CentipedeFx.DROP, COOLANT, 26, 6.5, 0.8, 0.34, 14.0)
		CentipedeFx.burst(_host(), dome, CentipedeFx.PUFF, Color(COOLANT, 0.7), 14, 3.0, 1.1, 1.3, -1.0)
		CentipedeFx.puddle(_host(), HarvesterFx.ground(_boss.global_position, 0.0), 3.0, 6.0, COOLANT, Color("#1C5E66"), 0.8)
		_flash(dome, COOLANT, 5.0, 5.0)
	)
	_at(2.35 * k, func() -> void:
		var plant := _boss.get_bone_position("Trapped_Plant")
		CentipedeFx.free_after(CentipedeFx.column(_host(), HarvesterFx.ground(_boss.global_position), 1.6, 0.7, 8.0, Color("#FFF0B0"), 1.0), 5.0)
		CentipedeFx.shockwave(_host(), HarvesterFx.ground(_boss.global_position), 9.0, LEAF, 0.9)
		CentipedeFx.burst(_host(), plant, CentipedeFx.PETAL, LEAF, 22, 4.2, 2.2, 0.42, 1.4)
		CentipedeFx.burst(_host(), plant, CentipedeFx.PETAL, PETAL, 18, 3.4, 2.6, 0.38, 1.0)
		_flash(plant, PETAL, 6.0, 2.4)
	)


# --- Boss signals -----------------------------------------------------------

func _on_part_broken(part: StringName, _count: int) -> void:
	var at := _boss.get_bone_position(PART_BONES[part])
	HarvesterFx.explosion(_host(), at, 1.3)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, CRIMSON_PAINT, 16, 8.5, 1.0, 0.44, 16.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, IRON, 10, 7.0, 0.9, 0.34, 16.0)
	_flash(at, HOT, 6.0, 10.0)
	_shake(0.6)
	# The exposed machinery keeps leaking for the rest of the fight.
	var leak := _emitter(CentipedeFx.PUFF, STEAM if part == HarvesterBoss.PART_BOILER else SOOT, 10, 2.2, 0.9, 0.6, -1.8, 25.0)
	leak.emitting = true
	_part_leaks[part] = leak


func _on_part_damaged(part: StringName, ratio: float) -> void:
	var at := _boss.get_bone_position(PART_BONES[part])
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, CRIMSON_PAINT, 3 if ratio > 0.5 else 6, 5.0, 0.6, 0.24, 14.0)


func _on_frenzy_started() -> void:
	_heat = 1.0
	_heat_target = _heat_for(_state)
	_chimney_blast(1.6)
	CentipedeFx.shockwave(_host(), HarvesterFx.ground(_boss.global_position), 7.0, DANGER, 0.55)
	_flash(_boss.global_position + Vector3(0.0, 2.5, 0.0), DANGER, 8.0, 6.0)
	_shake(0.7)
	for smoke in _chimney_smoke:
		smoke.color = Color(FIRE, 0.85)
		smoke.initial_velocity_max = 3.0
	if _eyes_material != null:
		_eyes_material.albedo_color = DANGER
		_eyes_material.emission = DANGER


func _on_furnace_choked() -> void:
	var mouth := _boss.to_global(HarvesterBoss.FURNACE_MOUTH)
	CentipedeFx.burst(_host(), mouth, CentipedeFx.PUFF, COOLANT, 12, 5.0, 0.6, 1.0, -1.0, -_boss.global_basis.z, 55.0)
	CentipedeFx.shockwave(_host(), HarvesterFx.ground(mouth), 3.4, COOLANT, 0.4)


func _on_missile_launched(missile: HomingScrapMissile) -> void:
	var at := missile.global_position
	var forward := -_boss.global_basis.z
	CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, HOT, 4, 3.0, 0.2, 0.6, 0.0, forward, 30.0)
	CentipedeFx.burst(_host(), at - forward * 1.4, CentipedeFx.PUFF, SMOKE, 6, 3.6, 0.6, 0.75, -0.8, -forward, 35.0)
	_shake(0.12)


func _on_slag_launched(_hazard: MoltenSlagHazard, index: int) -> void:
	var at := _boss.get_bone_position(CHIMNEYS[index % 2]) + Vector3(0.0, 1.0, 0.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, FIRE, 7, 5.0, 0.32, 0.75, 0.0, Vector3.UP, 28.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, SOOT, 5, 3.2, 0.7, 0.85, -1.5, Vector3.UP, 35.0)
	_flash(at, FIRE, 3.0, 12.0)
	_shake(0.14)


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	if _boss.health.is_dead:
		return
	var at := _boss.global_position + Vector3(0.0, 1.0, 0.0)
	if hit_data != null and is_instance_valid(hit_data.source) and hit_data.source is Node3D:
		var to_source := (hit_data.source as Node3D).global_position - _boss.global_position
		to_source.y = 0.0
		at += to_source.limit_length(1.4)
	var heavy := hit_data != null and hit_data.is_heavy()
	CentipedeFx.burst(_host(), at, CentipedeFx.SPARK, HOT, 14 if heavy else 7, 7.5, 0.26, 0.34, 12.0)
	if heavy:
		CentipedeFx.burst(_host(), at, CentipedeFx.STAR, HOT, 3, 3.0, 0.3, 0.5, 0.0)


# --- Helpers ----------------------------------------------------------------

func _host() -> Node:
	return _boss.get_parent()


func _floor_transform() -> Transform3D:
	return Transform3D(_boss.global_basis, HarvesterFx.ground(_boss.global_position))


func _ground_impact(at: Vector3, radius: float) -> void:
	CentipedeFx.shockwave(_host(), HarvesterFx.ground(at), radius * 1.3, AMBER, 0.38, 0.32)
	CentipedeFx.dust_ring(_host(), HarvesterFx.ground(at, 0.15), radius * 0.5, DUST, 20, 2.4, 1.0, 0.7)
	CentipedeFx.burst(_host(), HarvesterFx.ground(at, 0.2), CentipedeFx.SHARD, Color("#7A6A58"), 14, 8.0, 0.7, 0.36, 18.0)
	CentipedeFx.burst(_host(), HarvesterFx.ground(at, 0.3), CentipedeFx.SPARK, HOT, 10, 8.0, 0.3, 0.36, 12.0)


## Fire (or, at 0 `power`, just steam) out of both chimneys.
func _chimney_blast(power: float) -> void:
	for chimney in CHIMNEYS:
		var at := _boss.get_bone_position(chimney) + Vector3(0.0, 1.0, 0.0)
		if power > 0.0:
			CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, FIRE, int(6 + 8 * power), 4.0 + 5.0 * power, 0.45, 0.7 + 0.3 * power, -1.0, Vector3.UP, 16.0)
		CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, SOOT if power > 0.0 else STEAM, 8, 4.5, 0.9, 0.95, -1.5, Vector3.UP, 24.0)


func _flash(at: Vector3, color: Color, energy: float, decay: float) -> void:
	_flash_light.global_position = at
	_flash_light.light_color = color
	_flash_light.light_energy = energy
	_flash_decay = decay
	_flash_light.visible = true


func _shake(amount: float) -> void:
	if not is_inside_tree():
		return
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)
