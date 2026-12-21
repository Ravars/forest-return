class_name CombatJuiceController
extends Node
## Drives Forest Return's procedural 3D VFX, hit-stop, squash & stretch,
## dash afterimages, swing arcs, ground shockwaves, root spikes, and camera shake.
## Self-contained and GL-Compatibility safe (no external shader/texture dependencies).

@export var player_path: NodePath
@export var enable_hit_stop: bool = true
@export var enable_camera_shake: bool = true
@export var enable_squash_stretch: bool = true
@export var enable_sfx: bool = true
@export var hit_stop_time_scale: float = 0.03

const SFX_DASH := preload("res://assets/audio/player/tank/tank_dash_rootstep.wav")
const SFX_COMBO1 := preload("res://assets/audio/player/tank/tank_combo1_cleave.wav")
const SFX_COMBO2 := preload("res://assets/audio/player/tank/tank_combo2_reverse.wav")
const SFX_COMBO3_SLAM := preload("res://assets/audio/player/tank/tank_combo3_slam.wav")
const SFX_UPPERCUT := preload("res://assets/audio/player/tank/tank_dash_uppercut.wav")
const SFX_CHARGE_READY := preload("res://assets/audio/player/tank/tank_heavy_charge_ready.wav")
const SFX_HEAVY_SLAM := preload("res://assets/audio/player/tank/tank_heavy_release_slam.wav")
const SFX_ROOT_SLAM := preload("res://assets/audio/player/tank/tank_special_rootslam.wav")
const SFX_HIT_LIGHT := preload("res://assets/audio/player/tank/tank_hit_light.wav")
const SFX_IMPACT_LIGHT := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const SFX_IMPACT_MID := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const SFX_IMPACT_HEAVY := preload("res://assets/audio/shared/shared_maul_impact_heavy.wav")
const SFX_ARMOR_DEFLECT := preload("res://assets/audio/shared/shared_armor_deflect.wav")
const SFX_PLAYER_SPAWN := preload("res://assets/audio/shared/shared_player_spawn.wav")
const SFX_REBIRTH_RISE := preload("res://assets/audio/player/tank/tank_rebirth_rise.wav")
const SFX_FOOTSTEP := preload("res://assets/audio/player/tank/tank_footstep_wood.wav")
const SFX_CHARGE_LOOP := preload("res://assets/audio/player/tank/tank_heavy_charge_loop.wav")

const COLOR_SAP_EMERALD := Color("#4DFF33")
const COLOR_SPIRIT_CYAN := Color("#66FFF0")
const COLOR_HEARTWOOD_GOLD := Color("#E8A848")
const COLOR_SPARK_AMBER := Color("#FF9E2C")
const COLOR_FLASH_WHITE := Color("#FFFFFF")
const COLOR_BARK_DARK := Color("#523A28")

var _player: PlayerTank = null
var _hit_stop_until_msec: int = 0
var _hit_stop_active: bool = false
var _charge_ring: MeshInstance3D = null
var _charge_ready_played: bool = false
var _base_visuals_scale: Vector3 = Vector3.ONE
var _squash_tween: Tween = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _charge_loop_player: AudioStreamPlayer = null
var _footstep_timer: float = 0.0


func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerTank
	if _player == null and get_parent() is PlayerTank:
		_player = get_parent() as PlayerTank
	if _player == null:
		return

	if _player.visuals != null:
		_base_visuals_scale = _player.visuals.scale

	if not _player.combat_vfx_event.is_connected(_on_vfx_event):
		_player.combat_vfx_event.connect(_on_vfx_event)
	if not _player.hit_stop_requested.is_connected(_on_hit_stop_requested):
		_player.hit_stop_requested.connect(_on_hit_stop_requested)
	if not _player.charge_progress_changed.is_connected(_on_charge_progress_changed):
		_player.charge_progress_changed.connect(_on_charge_progress_changed)

	_create_charge_ring()
	_create_sfx_pool()
	_play_sfx(SFX_REBIRTH_RISE if _player.start_with_rebirth else SFX_PLAYER_SPAWN, -2.5, 1.0, &"SFX")


func _process(delta: float) -> void:
	if _player == null or not enable_sfx:
		return
	var state := _player.state_machine.current_state
	if state != null and state.name == &"Move_Run":
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.36
			_play_sfx(SFX_FOOTSTEP, -8.5, randf_range(0.90, 1.10), &"Foley")
	else:
		_footstep_timer = 0.08


func _exit_tree() -> void:
	if _hit_stop_active:
		Engine.time_scale = 1.0
		_hit_stop_active = false


func _get_camera() -> IsometricFollowCamera:
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam is IsometricFollowCamera:
		return cam as IsometricFollowCamera
	var active := get_viewport().get_camera_3d()
	return active as IsometricFollowCamera


func _get_vfx_parent() -> Node:
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return _player.get_parent() if _player != null else self


func _on_hit_stop_requested(duration: float) -> void:
	if not enable_hit_stop or duration <= 0.0:
		return
	var now := Time.get_ticks_msec()
	var target := now + int(clampf(duration, 0.015, 0.14) * 1000.0)
	_hit_stop_until_msec = maxi(_hit_stop_until_msec, target)
	if _hit_stop_active:
		return
	_hit_stop_active = true
	Engine.time_scale = hit_stop_time_scale
	_wait_hit_stop_end()


func _wait_hit_stop_end() -> void:
	while is_inside_tree() and Time.get_ticks_msec() < _hit_stop_until_msec:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_hit_stop_active = false


func _on_charge_progress_changed(ratio: float) -> void:
	if _charge_ring == null:
		return
	if ratio <= 0.01:
		_charge_ring.visible = false
		_charge_ready_played = false
		if _charge_loop_player != null and _charge_loop_player.playing:
			_charge_loop_player.stop()
		return
	if _charge_loop_player != null and not _charge_loop_player.playing:
		_charge_loop_player.play()
	if _charge_loop_player != null:
		_charge_loop_player.pitch_scale = lerpf(0.88, 1.28, ratio)
	if ratio >= 0.99 and not _charge_ready_played:
		_charge_ready_played = true
		_play_sfx(SFX_CHARGE_READY, -3.0, 1.0, &"SFX")
	_charge_ring.visible = true
	var r := lerpf(0.6, 1.85, ratio)
	_charge_ring.scale = Vector3(r, 1.0, r)
	var mat := _charge_ring.material_override as StandardMaterial3D
	if mat != null:
		var pulse_color := COLOR_FLASH_WHITE if ratio >= 0.99 else COLOR_SPIRIT_CYAN
		mat.albedo_color = Color(pulse_color.r, pulse_color.g, pulse_color.b, lerpf(0.25, 0.85, ratio))


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	if _player == null:
		return
	var origin := _player.global_position
	var fwd := _player.movement.get_forward()

	match event_name:
		&"root_step_dash":
			_fx_dash(origin, fwd, payload.get("color", COLOR_SAP_EMERALD))
		&"combo_swing_active":
			_fx_combo_active(origin, fwd, String(payload.get("attack_name", "")))
		&"timber_breaker_release":
			_charge_ring.visible = false
			_apply_squash(Vector3(0.92, 1.12, 0.92), 0.14)
			_shake(0.18, fwd, 0.18, 1.2)
		&"timber_breaker_impact":
			_fx_heavy_slam(origin + fwd * 1.45, fwd, float(payload.get("charge_ratio", 0.5)))
		&"seismic_root_slam_windup":
			_apply_squash(Vector3(1.18, 0.78, 1.18), 0.18)
			_spawn_ring(origin + Vector3(0, 0.06, 0), 0.4, 2.2, COLOR_SPIRIT_CYAN, 0.25, 0.08)
		&"seismic_root_slam_shockwave":
			_fx_seismic_root_slam(payload.get("origin", origin))
		&"maul_impact":
			_fx_maul_impact(payload.get("position", origin + fwd * 1.2), int(payload.get("strength", 1)))
		&"super_armor_absorb":
			_spawn_ring(origin + Vector3(0, 0.9, 0), 0.4, 1.35, COLOR_SPIRIT_CYAN, 0.18, 0.12)
			_play_sfx(SFX_ARMOR_DEFLECT, -3.5, randf_range(0.95, 1.05), &"Impacts")
		&"hit_light_flinch":
			_shake(0.22, -fwd, 0.12, 0.0)
			_play_sfx(SFX_HIT_LIGHT, -2.5, randf_range(0.92, 1.08), &"Impacts")


func _fx_dash(origin: Vector3, fwd: Vector3, color: Color) -> void:
	_play_sfx(SFX_DASH, -2.0, randf_range(0.94, 1.06), &"Foley")
	_apply_squash(Vector3(0.84, 1.18, 1.22), 0.18)
	_shake(0.18, fwd, 0.22, 2.4)
	_spawn_ring(origin + Vector3(0, 0.08, 0), 0.35, 1.55, color, 0.22, 0.1)
	_spawn_debris_burst(origin + Vector3(0, 0.25, 0), -fwd, 8, color, 4.8, 0.28, 0.11)
	_spawn_dash_afterimages(fwd, color)


func _fx_combo_active(origin: Vector3, fwd: Vector3, attack_name: String) -> void:
	var lower := attack_name.to_lower()
	var is_earthshatter := lower.contains("earthshatter") or lower.contains("combo3")
	var is_reverse := lower.contains("reverse") or lower.contains("combo2")
	var is_uppercut := lower.contains("uppercut")

	if is_earthshatter:
		_play_sfx(SFX_COMBO3_SLAM, 0.0, randf_range(0.95, 1.04), &"Impacts")
		var slam_pos := origin + fwd * 1.55
		_apply_squash(Vector3(1.24, 0.72, 1.24), 0.22)
		_shake(0.55, fwd, 0.35, -2.2)
		_spawn_ring(slam_pos + Vector3(0, 0.06, 0), 0.4, 3.0, COLOR_SAP_EMERALD, 0.32, 0.18)
		_spawn_ring(slam_pos + Vector3(0, 0.09, 0), 0.3, 2.1, COLOR_HEARTWOOD_GOLD, 0.22, 0.12)
		_spawn_debris_burst(slam_pos + Vector3(0, 0.2, 0), Vector3.UP, 14, COLOR_BARK_DARK, 6.5, 0.42, 0.16)
		_spawn_debris_burst(slam_pos + Vector3(0, 0.25, 0), Vector3.UP, 8, COLOR_SAP_EMERALD, 5.5, 0.32, 0.10)
	elif is_uppercut:
		_play_sfx(SFX_UPPERCUT, -1.5, randf_range(0.95, 1.06), &"SFX")
		_apply_squash(Vector3(0.86, 1.22, 0.86), 0.18)
		_shake(0.28, fwd, 0.22, -1.0)
		_spawn_swing_arc(origin + Vector3(0, 1.0, 0), fwd, COLOR_SPIRIT_CYAN, 2.3, 120.0, true, 0.18)
		_spawn_debris_burst(origin + fwd * 1.1 + Vector3(0, 0.5, 0), fwd + Vector3.UP * 0.5, 7, COLOR_HEARTWOOD_GOLD, 5.0, 0.25, 0.09)
	else:
		_play_sfx(SFX_COMBO2 if is_reverse else SFX_COMBO1, -2.0, randf_range(0.93, 1.07), &"SFX")
		_apply_squash(Vector3(1.12, 0.90, 1.08), 0.14)
		_shake(0.16, fwd, 0.15, -0.6)
		_spawn_swing_arc(origin + Vector3(0, 1.05, 0), fwd, COLOR_HEARTWOOD_GOLD, 2.65, 165.0, is_reverse, 0.19)
		_spawn_debris_burst(origin + fwd * 1.3 + Vector3(0, 0.85, 0), fwd, 6, COLOR_SPARK_AMBER, 4.5, 0.22, 0.08)


func _fx_heavy_slam(slam_pos: Vector3, fwd: Vector3, charge_ratio: float) -> void:
	_play_sfx(SFX_HEAVY_SLAM, lerpf(-1.0, 1.0, charge_ratio), lerpf(1.04, 0.92, charge_ratio), &"Impacts")
	var scale_mult := lerpf(1.0, 1.55, charge_ratio)
	_apply_squash(Vector3(1.30, 0.66, 1.30), 0.26)
	_shake(lerpf(0.55, 0.85, charge_ratio), fwd, 0.45, lerpf(-1.8, -3.4, charge_ratio))
	_on_hit_stop_requested(lerpf(0.055, 0.085, charge_ratio))

	_spawn_ring(slam_pos + Vector3(0, 0.07, 0), 0.45, 3.6 * scale_mult, COLOR_SPIRIT_CYAN, 0.36, 0.22)
	_spawn_ring(slam_pos + Vector3(0, 0.11, 0), 0.35, 2.5 * scale_mult, COLOR_SAP_EMERALD, 0.28, 0.16)
	_spawn_impact_pillar(slam_pos, COLOR_SPIRIT_CYAN, 0.45 * scale_mult, 4.2 * scale_mult, 0.20)
	_spawn_debris_burst(slam_pos + Vector3(0, 0.25, 0), Vector3.UP, 18, COLOR_BARK_DARK, 7.2 * scale_mult, 0.48, 0.18)
	_spawn_debris_burst(slam_pos + Vector3(0, 0.35, 0), Vector3.UP, 12, COLOR_SPIRIT_CYAN, 6.8 * scale_mult, 0.36, 0.11)


func _fx_seismic_root_slam(origin: Vector3) -> void:
	_play_sfx(SFX_ROOT_SLAM, 1.0, randf_range(0.96, 1.03), &"Impacts")
	_apply_squash(Vector3(1.34, 0.62, 1.34), 0.28)
	_shake(0.90, Vector3.DOWN, 0.50, -3.8)
	_on_hit_stop_requested(0.075)

	_spawn_ring(origin + Vector3(0, 0.06, 0), 0.5, 4.2, COLOR_SAP_EMERALD, 0.42, 0.26)
	_spawn_ring(origin + Vector3(0, 0.12, 0), 0.4, 3.4, COLOR_SPIRIT_CYAN, 0.34, 0.18)
	_spawn_root_spikes(origin, 10, 2.9)
	_spawn_debris_burst(origin + Vector3(0, 0.2, 0), Vector3.UP, 20, COLOR_BARK_DARK, 7.5, 0.52, 0.19)
	_spawn_debris_burst(origin + Vector3(0, 0.3, 0), Vector3.UP, 14, COLOR_SAP_EMERALD, 6.2, 0.36, 0.12)


func _fx_maul_impact(pos: Vector3, strength: int) -> void:
	var is_heavy := strength >= HitData.HitStrength.HEAVY
	var impact_sfx := SFX_IMPACT_HEAVY if is_heavy else (SFX_IMPACT_MID if strength == HitData.HitStrength.MID else SFX_IMPACT_LIGHT)
	_play_sfx(impact_sfx, 0.0 if is_heavy else -2.5, randf_range(0.93, 1.07), &"Impacts")
	var trauma := 0.52 if is_heavy else (0.30 if strength == HitData.HitStrength.MID else 0.18)
	_shake(trauma, Vector3.ZERO, 0.0, -1.2 if is_heavy else -0.4)
	_spawn_ring(pos, 0.18, 1.65 if is_heavy else 1.05, COLOR_FLASH_WHITE, 0.14, 0.10)
	_spawn_debris_burst(pos, Vector3.UP, 12 if is_heavy else 7, COLOR_SPARK_AMBER, 6.5 if is_heavy else 4.8, 0.24, 0.09)
	_spawn_debris_burst(pos, Vector3.UP, 6 if is_heavy else 3, COLOR_FLASH_WHITE, 5.2, 0.16, 0.07)


func _shake(trauma: float, dir: Vector3, punch_strength: float, fov_delta: float) -> void:
	if not enable_camera_shake:
		return
	var cam := _get_camera()
	if cam == null:
		return
	if trauma > 0.0:
		cam.add_trauma(trauma)
	if punch_strength > 0.0:
		cam.punch(dir, punch_strength)
	if absf(fov_delta) > 0.01:
		cam.fov_kick(fov_delta)


func _apply_squash(target_scale: Vector3, return_duration: float) -> void:
	if not enable_squash_stretch or _player == null or _player.visuals == null:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_player.visuals.scale = _base_visuals_scale * target_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(_player.visuals, "scale", _base_visuals_scale, return_duration)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _create_charge_ring() -> void:
	_charge_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.02
	torus.rings = 24
	torus.ring_segments = 12
	_charge_ring.mesh = torus
	_charge_ring.position = Vector3(0.0, 0.08, 0.0)
	_charge_ring.material_override = _make_unshaded_mat(COLOR_SPIRIT_CYAN, 0.55)
	_charge_ring.visible = false
	_player.add_child.call_deferred(_charge_ring)


func _spawn_ring(pos: Vector3, start_r: float, end_r: float, color: Color, duration: float, thickness: float) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(1.0 - thickness, 0.1)
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 10
	mi.mesh = torus
	var mat := _make_unshaded_mat(color, 0.92)
	mi.material_override = mat
	_get_vfx_parent().add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3(start_r, 0.35, start_r)

	var t := create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(end_r, 0.15, end_r), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


func _spawn_swing_arc(origin: Vector3, fwd: Vector3, color: Color, radius: float, sweep_deg: float, reverse: bool, duration: float) -> void:
	var st := ImmediateMesh.new()
	var segments := 14
	var half_sweep := deg_to_rad(sweep_deg * 0.5)
	var inner_r := radius * 0.58

	st.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(segments + 1):
		var frac := float(i) / float(segments)
		var angle := lerpf(-half_sweep, half_sweep, frac)
		var edge_w := sin(frac * PI) # Tapered crescent ends!
		var outer := lerpf(inner_r, radius, 0.3 + 0.7 * edge_w)
		st.surface_add_vertex(Vector3(sin(angle) * inner_r, 0.0, -cos(angle) * inner_r))
		st.surface_add_vertex(Vector3(sin(angle) * outer, 0.0, -cos(angle) * outer))
	st.surface_end()

	var mi := MeshInstance3D.new()
	mi.mesh = st
	var mat := _make_unshaded_mat(color, 0.90)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	_get_vfx_parent().add_child(mi)
	mi.global_position = origin
	var flat_fwd := Vector3(fwd.x, 0.0, fwd.z)
	if flat_fwd.length_squared() > 0.0001:
		mi.look_at(origin + flat_fwd.normalized(), Vector3.UP)
	mi.rotate_object_local(Vector3.FORWARD, deg_to_rad(-18.0 if reverse else 18.0))

	var t := create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(1.12, 1.0, 1.12), duration).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


func _spawn_impact_pillar(pos: Vector3, color: Color, radius: float, height: float, duration: float) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.65
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	var mat := _make_unshaded_mat(color, 0.78)
	mi.material_override = mat
	_get_vfx_parent().add_child(mi)
	mi.global_position = pos + Vector3(0.0, height * 0.5, 0.0)

	var t := create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(1.45, 0.75, 1.45), duration).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


func _spawn_root_spikes(origin: Vector3, count: int, radius: float) -> void:
	for i in range(count):
		var angle := (TAU / float(count)) * float(i)
		var spike_pos := origin + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var mi := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.24
		cone.height = 1.65
		cone.radial_segments = 6
		mi.mesh = cone
		var mat := _make_unshaded_mat(COLOR_BARK_DARK if i % 2 == 0 else COLOR_SAP_EMERALD, 0.95)
		mi.material_override = mat
		_get_vfx_parent().add_child(mi)
		mi.global_position = spike_pos + Vector3(0.0, -0.5, 0.0)
		mi.rotation = Vector3(sin(angle) * 0.25, -angle, -cos(angle) * 0.25)

		var t := create_tween()
		t.tween_property(mi, "global_position:y", 0.75, 0.08).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.22)
		t.tween_property(mi, "global_position:y", -1.1, 0.28).set_ease(Tween.EASE_IN)
		t.tween_callback(mi.queue_free)


func _spawn_dash_afterimages(fwd: Vector3, color: Color) -> void:
	var origin := _player.global_position
	for i in range(3):
		var ghost := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.42
		capsule.height = 1.75
		ghost.mesh = capsule
		var mat := _make_unshaded_mat(color, 0.42 - float(i) * 0.08)
		ghost.material_override = mat
		_get_vfx_parent().add_child(ghost)
		ghost.global_position = origin + Vector3(0.0, 0.95, 0.0) + fwd * (float(i) * 0.55)

		var dur := 0.16 + float(i) * 0.05
		var t := create_tween().set_parallel(true)
		t.tween_property(ghost, "scale", Vector3(0.65, 1.12, 0.65), dur)
		t.tween_property(mat, "albedo_color:a", 0.0, dur)
		t.chain().tween_callback(ghost.queue_free)


func _spawn_debris_burst(pos: Vector3, base_dir: Vector3, count: int, color: Color, speed: float, duration: float, size: float) -> void:
	var dir_n := base_dir.normalized() if base_dir.length_squared() > 0.0001 else Vector3.UP
	for i in range(count):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(size, size, size * 1.4)
		mi.mesh = box
		var mat := _make_unshaded_mat(color, 0.95)
		mi.material_override = mat
		_get_vfx_parent().add_child(mi)
		mi.global_position = pos

		var rand_dir := (dir_n + Vector3(randf_range(-1.0, 1.0), randf_range(0.15, 1.15), randf_range(-1.0, 1.0))).normalized()
		var target_pos := pos + rand_dir * (speed * duration * randf_range(0.5, 1.1))
		target_pos.y = maxf(target_pos.y - 0.5, 0.08)

		var t := create_tween().set_parallel(true)
		t.tween_property(mi, "global_position", target_pos, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(mi, "rotation", Vector3(randf() * TAU, randf() * TAU, randf() * TAU), duration)
		t.tween_property(mi, "scale", Vector3.ONE * 0.15, duration).set_ease(Tween.EASE_IN)
		t.tween_property(mat, "albedo_color:a", 0.0, duration)
		t.chain().tween_callback(mi.queue_free)


func _make_unshaded_mat(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	return mat


func _create_sfx_pool() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)
	_charge_loop_player = AudioStreamPlayer.new()
	var loop_stream := SFX_CHARGE_LOOP
	if loop_stream is AudioStreamWAV:
		(loop_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	_charge_loop_player.stream = loop_stream
	_charge_loop_player.volume_db = -9.0
	_charge_loop_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(_charge_loop_player)


func _play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus_name: StringName = &"SFX") -> void:
	if not enable_sfx or stream == null or _sfx_players.is_empty():
		return
	var p := _sfx_players[_sfx_index % _sfx_players.size()]
	_sfx_index += 1
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"
	p.play()
