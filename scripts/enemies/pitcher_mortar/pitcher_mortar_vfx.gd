class_name PitcherMortarVfx
extends Node3D
## Every visual effect of The Pitcher-Mortar's body and its landing markers; holds no gameplay.
## The bomb and the pool draw themselves. Hot pink on the floor is where it lands, gold is the player's doing.

const COLOR_ACID := Color("#D4FF33")
const COLOR_DANGER := Color("#FF2A5F")
const COLOR_CRIMSON := Color("#B82334")
const COLOR_BRASS := Color("#8C723C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_LEAF := Color("#98C228")
const COLOR_STEAM := Color(0.80, 0.92, 0.45, 0.45)
const COLOR_SMOKE := Color(0.30, 0.34, 0.22, 0.65)
## When the lid pops open, as a part of the charge windup.
const LID_POP := 0.78

var mortar: PitcherMortarEnemy

var _markers: Array[MeshInstance3D] = []
var _marker_progress: Array[float] = []
var _rim: MeshInstance3D
var _acid_mat: StandardMaterial3D
var _vessel_mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _halo: Sprite3D
var _state: StringName = &""
var _state_time: float = 0.0
var _clock: float = 0.0
var _next_puff: float = 0.0
var _is_locked: bool = false
var _has_popped: bool = false
## Acid left in the vessel: drops with each shot, comes back during the refill.
var _level: float = 1.0


func setup(p_mortar: PitcherMortarEnemy) -> void:
	mortar = p_mortar
	_rim = mortar.model_root.find_child("PitcherMortar_CrimsonRim", true, false) as MeshInstance3D
	_own_materials(mortar.model_root)
	_halo = Sprite3D.new()
	_halo.texture = CentipedeFx.GLOW
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.modulate = COLOR_ACID
	_halo.top_level = true
	_halo.visible = false
	add_child(_halo)
	mortar.bomb_launched.connect(_on_bomb_launched)
	mortar.combat_vfx_event.connect(_on_vfx_event)
	mortar.state_machine.state_changed.connect(_on_state_changed)


## One danger disc per point; called every frame while the mortar still follows the player.
func show_markers(points: Array[Vector3]) -> void:
	var host := mortar.get_parent()
	if host == null:
		return
	if _markers.size() != points.size():
		clear_markers()
		for pt in points:
			var disc := CentipedeFx.ground_quad(host, pt, mortar.artillery_data.pool_radius, CentipedeFx.TELEGRAPH_SHADER)
			var mat := disc.material_override as ShaderMaterial
			mat.set_shader_parameter(&"color", COLOR_DANGER)
			mat.set_shader_parameter(&"core", Color(1.0, 0.96, 0.75))
			_markers.append(disc)
			_marker_progress.append(0.0)
	for i in points.size():
		if is_instance_valid(_markers[i]):
			_markers[i].global_position = points[i] + Vector3(0.0, 0.04, 0.0)


func clear_markers() -> void:
	for disc in _markers:
		if is_instance_valid(disc):
			disc.queue_free()
	_markers.clear()
	_marker_progress.clear()


## The bomb in flight takes the marker over. Returns how full it was.
func release_marker(index: int) -> float:
	if index >= _markers.size():
		return 0.0
	if is_instance_valid(_markers[index]):
		_markers[index].queue_free()
	return _marker_progress[index]


func _exit_tree() -> void:
	clear_markers()


func _process(delta: float) -> void:
	if mortar == null:
		return
	_clock += delta
	_state_time += delta
	_fill_markers()
	if _state == &"Mortar_ChargeWindup":
		_charge_beats()
	_update_glow(delta)
	if _clock >= _next_puff:
		_puff()


## Part of the way to the impact that is over; the bomb carries on from there.
func _fill_markers() -> void:
	var data := mortar.artillery_data
	for i in _markers.size():
		var launch_at := data.charge_windup_duration + PitcherMortarEnemy.FIRE_DELAY
		var passed := _state_time
		match _state:
			&"Mortar_Fire":
				passed += data.charge_windup_duration
			&"TripleLob_Barrage":
				launch_at = data.barrage_duration / float(_markers.size() + 1) * float(i + 1)
		_marker_progress[i] = minf(passed, launch_at) / (launch_at + data.bomb_flight_time)
		if is_instance_valid(_markers[i]):
			(_markers[i].material_override as ShaderMaterial).set_shader_parameter(&"progress", _marker_progress[i])


func _charge_beats() -> void:
	var data := mortar.artillery_data
	if not _is_locked and _state_time >= data.charge_tracking_lock_time:
		_is_locked = true
		for pt in mortar.locked_target_points:
			CentipedeFx.shockwave(mortar.get_parent(), pt + Vector3(0.0, 0.06, 0.0), data.pool_radius * 1.15, COLOR_DANGER, 0.3, 0.16)
	if not _has_popped and _state_time >= data.charge_windup_duration * LID_POP:
		_has_popped = true
		var mouth := _mouth()
		_star(mouth, COLOR_ACID, 1.7)
		_burst(mouth, CentipedeFx.DROP, COLOR_ACID, 8, 4.4, 0.45, 0.19, 11.0)
		_burst(mouth, CentipedeFx.PUFF, COLOR_STEAM, 4, 2.0, 0.6, 0.6, -1.0)


func _update_glow(delta: float) -> void:
	var acid := 0.35 + 1.0 * _level + 0.25 * sin(_clock * 3.5) * _level
	var vessel := 0.0
	var rim := 0.0
	var halo := 0.0
	match _state:
		&"Mortar_ChargeWindup":
			var p := clampf(_state_time / mortar.artillery_data.charge_windup_duration, 0.0, 1.0)
			# Beats faster and faster while it swells.
			var beat := 0.5 + 0.5 * sin(p * p * 44.0)
			acid = 1.4 + p * 1.6 + beat * p
			vessel = p * (0.35 + 0.35 * beat)
			rim = p * (0.5 + 1.2 * beat)
			halo = 0.4 + p * 1.7 + 0.25 * beat
		&"TripleLob_Barrage":
			acid = 2.4
			vessel = 0.3
			rim = 0.9 + 0.7 * sin(_clock * 22.0)
			halo = 1.7
		&"Mortar_RefillRecover":
			vessel = 0.35 * _level
			halo = 0.9 + 0.5 * _level
		&"Stagger_LidSnap":
			acid = 2.2 if fmod(_clock, 0.14) < 0.07 else 0.4
			vessel = 0.35 if fmod(_clock, 0.14) < 0.07 else 0.0
		&"Death":
			acid = 0.0
	var ease_in := clampf(delta * 18.0, 0.0, 1.0)
	if _acid_mat != null:
		_acid_mat.emission_energy_multiplier = lerpf(_acid_mat.emission_energy_multiplier, acid, ease_in)
	if _vessel_mat != null:
		_vessel_mat.emission_energy_multiplier = lerpf(_vessel_mat.emission_energy_multiplier, vessel, ease_in)
	if _rim_mat != null:
		_rim_mat.emission_energy_multiplier = lerpf(_rim_mat.emission_energy_multiplier, rim, ease_in)
	_halo.visible = halo > 0.0
	_halo.global_position = _mouth() if _state != &"Mortar_RefillRecover" else mortar.global_position + Vector3(0.0, _refill_height(), 0.0)
	_halo.pixel_size = halo / CentipedeFx.GLOW.get_width()
	_halo.modulate.a = 0.6


func _puff() -> void:
	_next_puff = _clock + 0.5
	var mouth := _mouth()
	match _state:
		&"Idle", &"Aim_Turn":
			_bubbles(1, 0.24)
			if randf() < 0.45:
				_burst(mouth, CentipedeFx.PUFF, Color(COLOR_STEAM, 0.3), 1, 0.6, 1.1, 0.5, -0.8)
		&"Mortar_ChargeWindup":
			var p := clampf(_state_time / mortar.artillery_data.charge_windup_duration, 0.0, 1.0)
			_next_puff = _clock + lerpf(0.12, 0.05, p)
			_bubbles(1 + int(p * 2.0), 0.22 + 0.16 * p)
			if p > 0.35:
				_burst(mouth, CentipedeFx.DROP, COLOR_ACID, 1, 2.8, 0.4, 0.16, 10.0)
		&"TripleLob_Barrage":
			_next_puff = _clock + 0.08
			_bubbles(2, 0.3)
		&"Mortar_RefillRecover":
			_next_puff = _clock + 0.09
			_level = clampf(_state_time / mortar.artillery_data.refill_duration, 0.2, 1.0)
			_refill()
		&"Stagger_LidSnap":
			_next_puff = _clock + 0.09
			for side: float in [-1.0, 1.0]:
				_burst(mouth, CentipedeFx.PUFF, COLOR_STEAM, 1, 3.4, 0.4, 0.42, 0.0, mortar.global_transform.basis.x * side + Vector3.UP * 0.25, 12.0)


func _bubbles(amount: int, size: float) -> void:
	var p := _burst(_mouth(), CentipedeFx.BUBBLE, COLOR_ACID, amount, 1.1, 0.55, size, -0.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2


## Acid climbs the vessel from the stem to the mouth.
func _refill() -> void:
	var p := _burst(mortar.global_position + Vector3(0.0, _refill_height(), 0.0), CentipedeFx.BUBBLE, COLOR_ACID, 3, 0.8, 0.35, 0.24, -1.5)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.5
	p.emission_ring_inner_radius = 0.42
	p.emission_ring_height = 0.05
	_bubbles(1, 0.18)
	if randf() < 0.4:
		_burst(_mouth(), CentipedeFx.DROP, COLOR_ACID, 1, 1.0, 0.5, 0.15, 9.0)


func _refill_height() -> float:
	return lerpf(0.35, 1.3, _level)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_puff = _clock
	_is_locked = false
	_has_popped = false
	if to == &"Mortar_ChargeWindup" or to == &"TripleLob_Barrage" or to == &"Idle":
		_level = 1.0


func _on_bomb_launched(bomb: DigestiveAcidBomb) -> void:
	var host := mortar.get_parent()
	if host == null or bomb == null:
		return
	_level = 0.2 if _state != &"TripleLob_Barrage" else _level
	var mouth := _mouth()
	var ground := mortar.global_position + Vector3(0.0, 0.08, 0.0)
	_star(mouth, Color(1.0, 1.0, 0.8), 2.1)
	CentipedeFx.column(host, mouth - Vector3(0.0, 0.1, 0.0), 0.22, 0.75, 1.5, COLOR_ACID, 0.0, 0.26)
	_burst(mouth, CentipedeFx.DROP, COLOR_ACID, 10, 6.0, 0.5, 0.22, 12.0, Vector3.UP, 32.0)
	_burst(mouth, CentipedeFx.PUFF, COLOR_SMOKE, 6, 2.6, 0.9, 0.75, -1.1, Vector3.UP, 40.0)
	# Recoil: the tripod is pushed into the floor.
	CentipedeFx.dust_ring(host, ground, 0.6, Color(0.60, 0.62, 0.52, 0.6), 9, 2.6, 0.6, 0.5)
	CentipedeFx.shockwave(host, ground, 1.3, Color(0.75, 0.80, 0.60, 0.8), 0.25)
	_trauma(0.08)


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := mortar.get_parent()
	if host == null:
		return
	var mouth := _mouth()
	var belly := mortar.global_position + Vector3(0.0, 0.9, 0.0)
	var ground := mortar.global_position + Vector3(0.0, 0.08, 0.0)
	match event_name:
		&"pitcher_mortar_hit_react":
			_burst(belly, CentipedeFx.DROP, COLOR_ACID, 7, 3.8, 0.4, 0.18, 10.0)
			_burst(mouth, CentipedeFx.DROP, COLOR_ACID, 3, 2.4, 0.5, 0.16, 10.0)
		&"pitcher_mortar_lid_snap":
			_star(mouth, COLOR_GOLD, 2.2)
			_burst(mouth, CentipedeFx.SPARK, COLOR_GOLD, 12, 7.0, 0.3, 0.2, 8.0)
			_burst(mouth, CentipedeFx.SHARD, COLOR_CRIMSON, 6, 4.0, 0.5, 0.18, 12.0)
			CentipedeFx.shockwave(host, ground, 1.4, COLOR_GOLD, 0.3)
			_trauma(0.1)
		&"pitcher_mortar_death":
			_star(belly, COLOR_ACID, 2.6)
			CentipedeFx.column(host, ground, 0.4, 1.3, 1.8, COLOR_ACID, 0.0, 0.4)
			CentipedeFx.shockwave(host, ground, 2.0, COLOR_LEAF, 0.4)
			_burst(belly, CentipedeFx.DROP, COLOR_ACID, 16, 5.6, 0.7, 0.24, 12.0)
			_burst(belly, CentipedeFx.PETAL, COLOR_LEAF, 9, 4.0, 1.1, 0.26, 4.0)
			_burst(belly, CentipedeFx.SHARD, COLOR_BRASS, 8, 5.0, 0.8, 0.22, 13.0)
			var nectar := _burst(belly, CentipedeFx.GLOW, COLOR_GOLD, 14, 1.4, 1.9, 0.3, -1.1)
			nectar.explosiveness = 0.35
			nectar.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			nectar.emission_sphere_radius = 0.6
			_trauma(0.14)


func _mouth() -> Vector3:
	if _rim == null or not _rim.is_inside_tree():
		return mortar.global_position + Vector3(0.0, 1.45, 0.0)
	return _rim.global_transform * _rim.get_aabb().get_center()


func _burst(at: Vector3, tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, dir: Vector3 = Vector3.UP, spread: float = 75.0) -> CPUParticles3D:
	return CentipedeFx.burst(mortar.get_parent(), at, tex, color, amount, speed, life, size, gravity, dir.normalized(), spread)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := _burst(at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copies of the glowing materials, so each mortar swells by itself.
func _own_materials(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.contains("AcidGlow"):
				if _acid_mat == null:
					_acid_mat = mat.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(i, _acid_mat)
			elif mat.resource_name.contains("Chartreuse"):
				_vessel_mat = _glowing_copy(mat, COLOR_ACID)
				mi.set_surface_override_material(i, _vessel_mat)
			elif mi == _rim:
				_rim_mat = _glowing_copy(mat, COLOR_DANGER)
				mi.set_surface_override_material(i, _rim_mat)
	for child in node.get_children():
		_own_materials(child)


func _glowing_copy(mat: StandardMaterial3D, color: Color) -> StandardMaterial3D:
	var copy := mat.duplicate() as StandardMaterial3D
	copy.emission_enabled = true
	copy.emission = color
	copy.emission_energy_multiplier = 0.0
	return copy
