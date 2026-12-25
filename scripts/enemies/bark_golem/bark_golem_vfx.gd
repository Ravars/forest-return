class_name BarkGolemVfx
extends Node3D
## Every visual effect of The Bark-Golem. Listens to its signals, combat_vfx_event and state changes; holds no gameplay.
## Crimson #FF2A5F only marks where an attack will land, amber is its sap, yellow the broken guard, green the freed tree.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const TELEGRAPH_SHADER := preload("res://assets/vfx/centipede/shaders/fx_telegraph.gdshader")
const COLOR_DANGER := BarkGolemEnemy.COLOR_DANGER_CRIMSON
const COLOR_SAP := BarkGolemEnemy.COLOR_BARK_AMBER
const COLOR_BREAK := BarkGolemEnemy.COLOR_GUARD_BREAK_YELLOW
const COLOR_LEAF := Color("#8DCB3E")
const COLOR_SPORE := Color("#FFE08A")
const COLOR_BLUE := Color("#40C4FF")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.75)
const CORE := Vector3(0.0, 1.38, -0.62)
const WEDGE_REACH := 6.4
const WEDGE_HALF_ANGLE := deg_to_rad(46.0)
const DIZZY_STARS := 4
const ARMOR_BURST_TIME := 0.30
const BLOOM_TIME := 0.52

var golem: BarkGolemEnemy
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _slab_bone: int = -1
var _slab: MeshInstance3D
var _stump: MeshInstance3D
var _bloom: MeshInstance3D
var _sap_material: StandardMaterial3D
var _eye_material: StandardMaterial3D
var _halo: MeshInstance3D
var _halo_material: StandardMaterial3D
var _wedge_materials: Array[ShaderMaterial] = []
var _stars: Node3D
var _spores: CPUParticles3D
var _state: StringName = &""
var _state_time: float = 0.0
var _next_puff: float = 0.0
var _last_walk: float = 0.0
## Timed beats of the current state already played.
var _beats: int = 0


func setup(p_golem: BarkGolemEnemy) -> void:
	golem = p_golem
	var players := golem.model_root.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_player = players[0]
	var skeletons := golem.model_root.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons[0]
		_slab_bone = _skeleton.find_bone("Slab")
	_slab = _find_mesh("BarkGolem_ShieldSlab")
	_stump = _find_mesh("BarkGolem_ShieldStump")
	_bloom = _find_mesh("BarkGolem_Bloom")
	_set_shield_whole(true)
	if _bloom != null:
		_bloom.visible = false
	_collect_glows()
	_build_wedge()
	_build_halo()
	_build_stars()
	golem.combat_vfx_event.connect(_on_vfx_event)
	golem.shield_blocked.connect(_on_shield_blocked)
	golem.health.damaged.connect(_on_damaged)
	golem.state_machine.state_changed.connect(_on_state_changed)


func is_shield_whole() -> bool:
	return _slab != null and _slab.visible


func _process(delta: float) -> void:
	if golem == null:
		return
	_state_time += delta
	_update_glow(delta)
	if _stars.visible:
		_stars.rotation.y += delta * 3.6
	match _state:
		&"Move_Stomp":
			_update_footsteps()
		&"Slam_Windup":
			_update_windup()
		&"ShieldBash_Swipe":
			_update_bash()
		&"Stagger_ExposedLoop":
			_update_exposed()
		&"Slam_Recovery":
			if _beat(0, 0.16):
				_throw(BarkGolemDebris.splinter(), _at(Vector3(0.0, 0.2, -1.3)), Vector3.UP, 5, 3.5, 0.6, 0.35, 0.6)
				CentipedeFx.dust_ring(golem.get_parent(), _at(Vector3(0.0, 0.08, -1.3)), 0.5, COLOR_DUST, 6, 1.6, 0.6, 0.5)
		&"Death":
			_update_death()
		&"Idle", &"":
			_update_idle()


# --- glow ---------------------------------------------------------------------

func _update_glow(delta: float) -> void:
	var sap := 1.3 + 0.35 * sin(_state_time * 3.5)
	var halo := 0.20
	match _state:
		&"Slam_Windup":
			var f := clampf(_state_time / golem.combat_data.slam_windup_duration, 0.0, 1.0)
			sap = 1.4 + 3.4 * f + 0.9 * f * sin(_state_time * 48.0)
			halo = 0.25 + 0.75 * f
		&"Slam_Impact":
			sap = 4.0
			halo = 0.7
		&"ShieldBreak_Stagger":
			sap = 3.2 if fmod(_state_time, 0.11) < 0.06 else 0.7
			halo = 0.6
		&"Stagger_ExposedLoop":
			sap = 3.0 + 1.6 * sin(_state_time * 9.0)
			halo = 0.85 + 0.25 * sin(_state_time * 9.0)
		&"Death":
			sap = 4.5 * (1.0 - smoothstep(0.35, 0.9, _state_time)) + 0.8
			halo = 1.2 * (1.0 - smoothstep(0.5, 1.1, _state_time))
	var step := clampf(delta * 14.0, 0.0, 1.0)
	if _sap_material != null:
		_sap_material.emission_energy_multiplier = lerpf(_sap_material.emission_energy_multiplier, sap, step)
		_eye_material.emission_energy_multiplier = lerpf(_eye_material.emission_energy_multiplier, 0.25 if _state in [&"Stagger_ExposedLoop", &"Death"] else 1.2 + sap * 0.4, step)
		if _state == &"Death":
			_sap_material.emission = _sap_material.emission.lerp(COLOR_LEAF, clampf(delta * 3.0, 0.0, 1.0))
	# The torso sways, so the halo rides on the bone.
	if _skeleton != null:
		var chest := _skeleton.find_bone("Torso")
		if chest >= 0:
			_halo.global_position = _skeleton.global_transform * _skeleton.get_bone_global_pose(chest) * Vector3(0.0, 0.38, 0.62)
	_halo_material.albedo_color = Color(COLOR_SAP, clampf(lerpf(_halo_material.albedo_color.a, halo * 0.55, step), 0.0, 1.0))
	_halo.scale = Vector3.ONE * (0.7 + halo * 0.8)


# --- walking and idling ---------------------------------------------------------

## A foot lands at the start and in the middle of the walk clip.
func _update_footsteps() -> void:
	if _player == null or _player.current_animation_length <= 0.0:
		return
	var at := fposmod(_player.current_animation_position / _player.current_animation_length, 1.0)
	if _state_time > 0.12:
		if at < _last_walk:
			_stomp(1.0)
		elif _last_walk < 0.5 and at >= 0.5:
			_stomp(-1.0)
	_last_walk = at


func _stomp(side: float) -> void:
	var host := golem.get_parent()
	var foot := _at(Vector3(0.45 * side, 0.07, -0.45))
	CentipedeFx.dust_ring(host, foot, 0.28, COLOR_DUST, 7, 1.9, 0.55, 0.5)
	CentipedeFx.shockwave(host, foot, 0.75, Color(COLOR_DUST, 0.6), 0.22, 0.2)
	_throw(BarkGolemDebris.splinter(), foot, Vector3.UP, 2, 2.6, 0.6, 0.16, 0.45)
	_trauma(0.045)


func _update_idle() -> void:
	if _state_time < _next_puff:
		return
	_next_puff = _state_time + randf_range(0.7, 1.3)
	var host := golem.get_parent()
	CentipedeFx.burst(host, _at(CORE), CentipedeFx.GLOW, COLOR_SAP, 2, 0.5, 1.0, 0.14, -0.7)
	CentipedeFx.burst(host, _at(Vector3(randf_range(-0.8, 0.8), 2.1, 0.1)), CentipedeFx.PETAL, COLOR_LEAF, 1, 0.4, 1.3, 0.20, 1.4)


# --- slam ----------------------------------------------------------------------

func _update_windup() -> void:
	var data := golem.combat_data
	# The fill reaches the rim when the hitbox opens, not when the pose ends.
	var progress := clampf(_state_time / (data.slam_windup_duration + data.slam_hitbox_start), 0.0, 1.0)
	for mat in _wedge_materials:
		mat.set_shader_parameter(&"progress", progress)
	var host := golem.get_parent()
	if _beat(0, 0.10):
		CentipedeFx.dust_ring(host, _at(Vector3(0.0, 0.07, 0.0)), 0.7, COLOR_DUST, 9, 1.8, 0.6, 0.5)
	if _state_time >= _next_puff:
		# The bark groans open: chips jump off and sap embers climb towards the raised slab.
		_next_puff = _state_time + 0.13
		_throw(BarkGolemDebris.splinter(), _at(Vector3(randf_range(-0.5, 0.5), 1.6, -0.45)), Vector3(0.0, 0.5, 0.0) - _back() * 0.4, 2, 2.6, 0.6, 0.20, 0.5)
		CentipedeFx.burst(host, _at(CORE + Vector3(0.0, 0.2, 0.0)), CentipedeFx.GLOW, COLOR_SAP, 3, 2.6, 0.5, 0.24, -3.0, Vector3.UP, 40.0)
	if _beat(1, 0.74):
		_star(_at(Vector3(0.0, 2.9, 0.1)), Color.WHITE, 1.5)


func _slam(direction: Vector3) -> void:
	var host := golem.get_parent()
	var forward := direction if direction.length_squared() > 0.01 else golem.movement.get_forward()
	var at := golem.global_position + forward * 1.45 + Vector3(0.0, 0.07, 0.0)
	BarkGolemCrater.open(host, golem.global_position, forward)
	_star(at + Vector3(0.0, 0.5, 0.0), Color.WHITE, 2.8)
	CentipedeFx.shockwave(host, at + Vector3(0.0, 0.03, 0.0), 2.7, COLOR_SAP, 0.34, 0.26)
	CentipedeFx.dust_ring(host, at, 0.8, COLOR_DUST, 16, 4.2, 1.05, 0.7)
	CentipedeFx.burst(host, at + forward * 0.4, CentipedeFx.PUFF, COLOR_DUST, 8, 6.5, 0.6, 0.95, -0.4, (forward + Vector3.UP * 0.25).normalized(), 38.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_SAP, 14, 10.0, 0.32, 0.22, 10.0, (forward + Vector3.UP * 0.7).normalized(), 55.0)
	_throw(BarkGolemDebris.splinter(), at + Vector3(0.0, 0.2, 0.0), (forward * 0.7 + Vector3.UP).normalized(), 12, 8.0, 0.7, 0.42, 0.9)
	_trauma(0.18)


# --- shield ----------------------------------------------------------------------

func _on_shield_blocked(_hit_data: HitData) -> void:
	var host := golem.get_parent()
	if host == null:
		return
	var forward := golem.movement.get_forward()
	var at := _at(Vector3(0.35, 1.25, -1.0))
	_star(at + forward * 0.15, Color("#FFF1CF"), 1.5)
	CentipedeFx.slash(host, Transform3D(golem.global_transform.basis.orthonormalized(), _at(Vector3(0.15, 1.2, 0.0))), 0.95, 1.45, -58.0, 116.0, COLOR_SAP, 0.20, 0.25)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, Color("#FFD9A0"), 12, 8.0, 0.24, 0.18, 8.0, (forward + Vector3.UP * 0.4).normalized(), 70.0)
	_throw(BarkGolemDebris.splinter(), at, (forward + Vector3.UP * 0.8).normalized(), 5, 5.0, 0.6, 0.24, 0.6)
	_trauma(0.06)


func _update_bash() -> void:
	var data := golem.combat_data
	var host := golem.get_parent()
	if _beat(0, 0.0):
		var warn := CentipedeFx.telegraph(host, _at(Vector3(0.0, 0.08, -1.25)), 1.35, data.bash_hitbox_start, COLOR_DANGER)
		CentipedeFx.free_after(warn, data.bash_hitbox_start + 0.03)
		_star(_at(Vector3(0.9, 1.7, -0.4)), Color.WHITE, 1.0)
	if _beat(1, data.bash_hitbox_start - 0.02):
		var forward := golem.movement.get_forward()
		var turn := golem.global_transform.basis.orthonormalized()
		CentipedeFx.slash(host, Transform3D(turn, _at(Vector3(0.0, 0.95, 0.0))), 0.85, 2.2, 78.0, -156.0, COLOR_SAP, 0.24, 0.35)
		CentipedeFx.burst(host, _at(Vector3(0.0, 0.1, -1.1)), CentipedeFx.PUFF, COLOR_DUST, 7, 5.0, 0.5, 0.7, -0.5, (forward - _right() * 0.8 + Vector3.UP * 0.2).normalized(), 35.0)
		_throw(BarkGolemDebris.splinter(), _at(Vector3(0.0, 1.0, -1.3)), (forward - _right()).normalized(), 4, 6.0, 0.4, 0.22, 0.5)
		_trauma(0.10)


## Swaps the slab for its broken stump and throws the boards off.
func break_shield() -> void:
	_set_shield_whole(false)
	var host := golem.get_parent()
	if host == null:
		return
	var forward := golem.movement.get_forward()
	var at := _at(Vector3(0.5, 1.3, -0.9))
	_throw(BarkGolemDebris.plank(), at, (forward * 0.5 + _right() * 0.5 + Vector3.UP * 0.9).normalized(), 5, 7.5, 0.55, 0.95, 1.5)
	_throw(BarkGolemDebris.splinter(), at, (forward * 0.4 + Vector3.UP * 0.7).normalized(), 16, 9.0, 0.9, 0.42, 1.0)
	_throw(BarkGolemDebris.bolt(), at, Vector3.UP, 6, 6.0, 0.9, 0.10, 1.1)
	_star(at, Color.WHITE, 2.6)
	_star(at + Vector3(0.0, 0.05, 0.0), COLOR_BREAK, 3.4)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_BREAK, 16, 11.0, 0.34, 0.24, 8.0)
	CentipedeFx.shockwave(host, _at(Vector3(0.0, 0.09, 0.0)), 2.6, COLOR_BREAK, 0.36, 0.22)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, COLOR_DUST, 6, 3.0, 0.6, 0.9, -0.6)


## Fresh wood grows back over the stump once the golem recovers.
func _regrow_shield() -> void:
	_set_shield_whole(true)
	if _skeleton != null and _slab_bone >= 0:
		var tw := create_tween()
		tw.tween_method(_set_slab_scale, 0.08, 1.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var at := _at(Vector3(0.6, 1.2, -0.75))
	CentipedeFx.burst(golem.get_parent(), at, CentipedeFx.PETAL, COLOR_LEAF, 9, 3.0, 0.7, 0.26, 3.0)
	CentipedeFx.burst(golem.get_parent(), at, CentipedeFx.GLOW, COLOR_SAP, 5, 1.6, 0.5, 0.4, -0.5)


func _set_slab_scale(value: float) -> void:
	_skeleton.set_bone_pose_scale(_slab_bone, Vector3.ONE * value)


func _set_shield_whole(whole: bool) -> void:
	if _slab != null:
		_slab.visible = whole
	if _stump != null:
		_stump.visible = not whole


# --- exposed core and hits ------------------------------------------------------

func _update_exposed() -> void:
	if _state_time < _next_puff:
		return
	_next_puff = _state_time + randf_range(0.10, 0.20)
	var host := golem.get_parent()
	var from := _at(CORE + Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.4), 0.1))
	CentipedeFx.arc(host, from, from + Vector3(randf_range(-0.6, 0.6), randf_range(0.1, 0.6), randf_range(-0.6, 0.6)), COLOR_BREAK if randf() < 0.6 else COLOR_BLUE, 0.04)
	CentipedeFx.burst(host, _at(CORE + Vector3(0.0, -0.1, -0.1)), CentipedeFx.DROP, COLOR_SAP, 2, 1.8, 0.55, 0.16, 9.0, -_back(), 50.0)


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	var host := golem.get_parent()
	if host == null or golem.health.is_dead:
		return
	var push := hit_data.knockback_direction if hit_data != null else Vector3.ZERO
	var at := _at(Vector3(0.0, 1.35, 0.0)) - push * 0.55
	_throw(BarkGolemDebris.splinter(), at, (Vector3.UP * 0.7 - push).normalized(), 5, 4.8, 0.6, 0.24, 0.6)
	CentipedeFx.burst(host, at, CentipedeFx.PETAL, COLOR_LEAF, 3, 2.4, 0.7, 0.22, 3.5)
	if _state == &"Stagger_ExposedLoop" or _state == &"ShieldBreak_Stagger":
		CentipedeFx.burst(host, _at(CORE), CentipedeFx.DROP, COLOR_SAP, 10, 5.0, 0.5, 0.22, 11.0)
		_star(_at(CORE + Vector3(0.0, 0.0, -0.2)), COLOR_SAP, 1.5)


# --- death -----------------------------------------------------------------------

func _update_death() -> void:
	var host := golem.get_parent()
	if _beat(0, 0.03):
		_star(_at(CORE), Color.WHITE, 2.0)
		for i in range(3):
			var from := _at(CORE + Vector3(randf_range(-0.7, 0.7), 0.0, 0.1))
			CentipedeFx.arc(host, from, from + Vector3(randf_range(-0.8, 0.8), 0.7, randf_range(-0.8, 0.8)), COLOR_BLUE, 0.05, 0.14)
	if _beat(1, ARMOR_BURST_TIME):
		var middle := _at(Vector3(0.0, 1.5, 0.0))
		_throw(BarkGolemDebris.bolt(), middle, Vector3.UP, 14, 7.0, 1.0, 0.12, 1.5)
		CentipedeFx.burst(host, middle, CentipedeFx.SPARK, COLOR_SAP, 16, 10.0, 0.34, 0.22, 9.0)
		CentipedeFx.burst(host, middle, CentipedeFx.PUFF, COLOR_SMOKE, 5, 2.2, 0.7, 0.9, -0.8)
		CentipedeFx.shockwave(host, _at(Vector3(0.0, 0.09, 0.0)), 2.2, COLOR_SAP, 0.3)
		_trauma(0.16)
	if _beat(2, BLOOM_TIME):
		var crown := _at(Vector3(0.0, 1.9, 0.0))
		CentipedeFx.column(host, _at(Vector3(0.0, 0.05, 0.0)), 0.9, 1.35, 2.0, COLOR_LEAF, 0.0, 0.38)
		CentipedeFx.shockwave(host, _at(Vector3(0.0, 0.10, 0.0)), 3.0, COLOR_LEAF, 0.5, 0.2)
		CentipedeFx.burst(host, crown, CentipedeFx.PETAL, COLOR_LEAF, 16, 5.0, 1.3, 0.30, 2.2)
		CentipedeFx.burst(host, crown, CentipedeFx.PETAL, COLOR_SPORE, 8, 4.0, 1.4, 0.24, 1.6)
		_start_spores(host)
	if _beat(3, 0.62):
		CentipedeFx.dust_ring(host, _at(Vector3(0.0, 0.07, 0.0)), 1.0, COLOR_DUST, 10, 2.4, 0.7, 0.6)


## Golden sap-spores drift up out of the freed tree. They outlive the golem's own node.
func _start_spores(host: Node) -> void:
	_spores = CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_SPORE, 26, 1.0, 1.8, 0.36, -0.9)
	_spores.explosiveness = 0.0
	_spores.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spores.emission_sphere_radius = 0.9
	host.add_child(_spores)
	_spores.global_position = _at(Vector3(0.0, 1.7, 0.0))
	_spores.emitting = true
	var tw := _spores.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_spores, ^"emitting", false, 0.0)
	tw.tween_interval(2.0)
	tw.tween_callback(_spores.queue_free)


# --- events ----------------------------------------------------------------------

func _on_state_changed(from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_puff = 0.0
	_last_walk = 0.0
	_beats = 0
	_stars.visible = to == &"Stagger_ExposedLoop"
	if to == &"Death":
		if _bloom != null:
			_bloom.visible = true
	elif from == &"Stagger_ExposedLoop" or (not is_shield_whole() and to != &"ShieldBreak_Stagger" and to != &"Stagger_ExposedLoop"):
		_regrow_shield()
	for mat in _wedge_materials:
		mat.set_shader_parameter(&"progress", 0.0)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	if golem.get_parent() == null:
		return
	match event_name:
		&"bark_golem_slam_impact":
			_slam(payload["direction"])
		&"bark_golem_shield_break":
			break_shield()


# --- helpers ---------------------------------------------------------------------

## True once per state, when its clock passes `time`.
func _beat(index: int, time: float) -> bool:
	if _state_time < time or _beats & (1 << index):
		return false
	_beats |= 1 << index
	return true


func _at(local: Vector3) -> Vector3:
	return golem.global_position + golem.global_transform.basis.orthonormalized() * local


func _back() -> Vector3:
	return golem.global_transform.basis.z.normalized()


func _right() -> Vector3:
	return golem.global_transform.basis.x.normalized()


func _throw(piece: Mesh, at: Vector3, direction: Vector3, count: int, speed: float, scatter: float, size: float, life: float) -> void:
	BarkGolemDebris.throw(golem.get_parent(), piece, at, golem.global_position.y, direction, count, speed, scatter, size, life)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(golem.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.20, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	golem.add_camera_trauma(amount)


func _find_mesh(mesh_name: String) -> MeshInstance3D:
	var found := golem.model_root.find_children(mesh_name, "MeshInstance3D", true, false)
	return found[0] if not found.is_empty() else null


## Own copies of the glowing materials, so each golem heats up by itself.
func _collect_glows() -> void:
	for node in golem.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.contains("SapGlow") and mi != _bloom:
				if _sap_material == null:
					_sap_material = mat.duplicate()
				mi.set_surface_override_material(i, _sap_material)
			elif mat.resource_name.contains("EyeGlow"):
				_eye_material = mat.duplicate()
				mi.set_surface_override_material(i, _eye_material)


## The scene's wedge node becomes the real splinter fan, with a disc where the fists come down.
func _build_wedge() -> void:
	var decal := golem.slam_wedge_decal
	decal.position = Vector3(0.0, 0.07, 0.0)
	decal.mesh = _fan_mesh()
	decal.material_override = _wedge_material(LANE_SHADER, 0.8)
	(decal.material_override as ShaderMaterial).set_shader_parameter(&"path_length", WEDGE_REACH)
	var disc := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.1, 2.8)
	disc.mesh = plane
	disc.material_override = _wedge_material(TELEGRAPH_SHADER, 1.0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(0.0, 0.015, golem.slam_hitbox.position.z)
	decal.add_child(disc)


func _wedge_material(shader: Shader, alpha: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"color", COLOR_DANGER)
	mat.set_shader_parameter(&"alpha", alpha)
	_wedge_materials.append(mat)
	return mat


## Fan around -Z; UV.x runs outwards, UV.y across.
static func _fan_mesh() -> ArrayMesh:
	const RAYS := 14
	const RINGS := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(RINGS + 1):
		for i in range(RAYS + 1):
			var across := i / float(RAYS)
			var outward := r / float(RINGS)
			var a := lerpf(-WEDGE_HALF_ANGLE, WEDGE_HALF_ANGLE, across)
			st.set_uv(Vector2(outward, across))
			st.add_vertex(Vector3(sin(a), 0.0, -cos(a)) * lerpf(0.45, WEDGE_REACH, outward))
	for r in range(RINGS):
		for i in range(RAYS):
			var k := r * (RAYS + 1) + i
			for corner: int in [k, k + 1, k + RAYS + 2, k, k + RAYS + 2, k + RAYS + 1]:
				st.add_index(corner)
	return st.commit()


func _build_halo() -> void:
	_halo_material = StandardMaterial3D.new()
	_halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo_material.billboard_keep_scale = true
	_halo_material.albedo_texture = CentipedeFx.GLOW
	_halo_material.albedo_color = Color(COLOR_SAP, 0.1)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	quad.material = _halo_material
	_halo = MeshInstance3D.new()
	_halo.mesh = quad
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position = CORE
	add_child(_halo)


func _build_stars() -> void:
	_stars = Node3D.new()
	_stars.position = Vector3(0.0, 2.45, -0.45)
	_stars.visible = false
	add_child(_stars)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = CentipedeFx.STAR
	mat.albedo_color = COLOR_BREAK
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.42
	quad.material = mat
	for i in range(DIZZY_STARS):
		var star := MeshInstance3D.new()
		star.mesh = quad
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * float(i) / float(DIZZY_STARS)
		star.position = Vector3(cos(angle) * 0.7, 0.0, sin(angle) * 0.7)
		_stars.add_child(star)
