class_name GlasswingSkimmerVfx
extends Node3D
## Every visual effect of The Glasswing Skimmer. Listens to its combat_vfx_event, needles, health and
## state changes; holds no gameplay. Cyan is its own light, hot pink on the floor is where the needles will fly.

const LANE_SHADER := preload("res://assets/vfx/centipede/shaders/fx_lane.gdshader")
const COLOR_DANGER := Color("#FF2A5F")
const COLOR_CYAN := Color("#00E5FF")
const COLOR_ICE := Color("#D8FBFF")
const COLOR_COBALT := Color("#2F78F0")
const COLOR_TEAL := Color("#0FD0A8")
const COLOR_VIOLET := Color("#8A62FF")
const COLOR_MIST := Color(0.72, 0.84, 0.90, 0.45)
const COLOR_SMOKE := Color(0.10, 0.12, 0.15, 0.8)
const COLOR_AMBER := Color("#FF9E2C")
const LANE_WIDTH := 0.7
const LASER_LENGTH := 13.0
const LASER_START := 0.4
const LASER_HEIGHT := 0.95
const GHOST_INTERVAL := 0.05
const CRASH_TIME := 0.72
const WINGS: Array[String] = ["Front_L", "Front_R", "Back_L", "Back_R"]

var skimmer: GlasswingSkimmerEnemy
var _lane: MeshInstance3D
var _lane_material := ShaderMaterial.new()
var _laser_material: StandardMaterial3D
var _halo: MeshInstance3D
var _halo_material: StandardMaterial3D
var _charge: Sprite3D
var _afterimage: ModelAfterimage
var _streams: Array[FloorRibbonTrail] = []
var _wings: Array[Node3D] = []
var _tail: Node3D
var _membrane: StandardMaterial3D
var _glow: StandardMaterial3D
var _sting_disc: MeshInstance3D
var _state: StringName = &""
var _clock: float = 0.0
var _state_time: float = 0.0
var _next_puff: float = 0.0
var _next_ghost: float = 0.0
var _ghost_count: int = 0
var _shot_flash: float = 0.0
var _is_locked: bool = false
var _has_crashed: bool = false


func setup(p_skimmer: GlasswingSkimmerEnemy) -> void:
	skimmer = p_skimmer
	_lane = _make_plane()
	_lane_material.shader = LANE_SHADER
	_lane_material.set_shader_parameter(&"color", COLOR_DANGER)
	_lane.material_override = _lane_material
	_halo = _make_plane()
	_halo.mesh = _soft_strip()
	_halo_material = SteelFx.glow_material(COLOR_CYAN)
	_halo.material_override = _halo_material
	_laser_material = SteelFx.glow_material(COLOR_CYAN)
	skimmer.laser_sight.material_override = _laser_material
	skimmer.laser_sight.top_level = true
	_charge = Sprite3D.new()
	_charge.texture = CentipedeFx.GLOW
	_charge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_charge.modulate = COLOR_CYAN
	_charge.visible = false
	add_child(_charge)
	_afterimage = ModelAfterimage.new(skimmer.model_root, ["Vein", "Rib", "Knee", "Mandible", "Joint", "Antenna", "Socket", "Optic", "Fin"])
	for i in 2:
		var stream := FloorRibbonTrail.new(12, 0.055)
		add_child(stream)
		_streams.append(stream)
	for wing in WINGS:
		_wings.append(skimmer.model_root.find_child("Wing_%s_Pivot" % wing, true, false) as Node3D)
	_tail = skimmer.model_root.find_child("Tail_Tip_Pivot", true, false) as Node3D
	_collect_glows()
	skimmer.combat_vfx_event.connect(_on_vfx_event)
	skimmer.needle_fired.connect(_on_needle_fired)
	skimmer.dive_hitbox.hit_landed.connect(_on_sting_landed)
	skimmer.health.damaged.connect(_on_damaged)
	skimmer.state_machine.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	if skimmer == null:
		return
	_clock += delta
	_state_time += delta
	_shot_flash = move_toward(_shot_flash, 0.0, delta * 8.0)
	_update_aim()
	_update_glows(delta)
	_update_streams()
	if _state == &"StrafeDash_Burst" and _clock >= _next_ghost:
		_next_ghost = _clock + GHOST_INTERVAL
		var tints: Array[Color] = [Color("#1258C9"), Color("#0FA88A"), Color("#5A3FD0"), Color("#0090C8")]
		_afterimage.spawn(skimmer.get_parent(), Color(tints[_ghost_count % tints.size()], 0.6), 0.34)
		_ghost_count += 1
	if _state == &"Death" and not _has_crashed and _state_time >= CRASH_TIME:
		_has_crashed = true
		_on_crashed()
	if _clock >= _next_puff:
		_update_timed_puffs()


## Laser and floor lane follow the locked aim. The lane stays until the last needle has left.
func _update_aim() -> void:
	var data := skimmer.combat_data
	var aiming := _state == &"Aim_LockWindup"
	var firing := _state == &"NeedleVolley_Fire"
	_lane.visible = aiming or firing
	_halo.visible = aiming
	_charge.visible = aiming or _shot_flash > 0.0
	if not _lane.visible:
		return
	var direction := skimmer.get_locked_aim_direction()
	var from := skimmer.global_position + Vector3(0.0, LASER_HEIGHT, 0.0)
	var length := LASER_LENGTH
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length, 1, [skimmer.get_rid()])
	var wall := skimmer.get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		length = maxf(from.distance_to(wall["position"]), 1.0)
	var ground := skimmer.global_position + Vector3(0.0, 0.08, 0.0)
	_place(_lane, ground, direction, 0.0, length, LANE_WIDTH)
	_lane_material.set_shader_parameter(&"path_length", length)
	_charge.global_position = from + direction * 0.7
	if firing:
		_lane_material.set_shader_parameter(&"progress", 1.0)
		_lane_material.set_shader_parameter(&"alpha", 1.0 - smoothstep(0.7, 1.0, _state_time / data.volley_fire_duration))
		_charge.pixel_size = 0.004 + 0.012 * _shot_flash
		return
	var f := clampf(_state_time / data.aim_lock_duration, 0.0, 1.0)
	_lane_material.set_shader_parameter(&"progress", f)
	_lane_material.set_shader_parameter(&"alpha", 1.0 if _is_locked else 0.7)
	# The beam narrows while it searches, then burns white once it has locked.
	var searching := 1.0 - clampf(_state_time / data.aim_tracking_lock_time, 0.0, 1.0)
	var flicker := 0.75 + 0.25 * sin(_clock * 70.0)
	var thickness := 1.1 if _is_locked else 0.55
	var beam := length - LASER_START
	var middle := from + direction * (LASER_START + beam * 0.5)
	skimmer.laser_sight.global_transform = Transform3D(Basis.looking_at(direction) * Basis.from_scale(Vector3(thickness, thickness, beam / LASER_LENGTH)), middle)
	_laser_material.albedo_color = COLOR_ICE if _is_locked else Color(COLOR_CYAN, 0.85 * flicker)
	_place(_halo, from, direction, LASER_START, length, 0.3 + 0.6 * searching)
	_halo_material.albedo_color = Color(COLOR_CYAN, 0.9 if _is_locked else 0.35 + 0.35 * f)
	_charge.pixel_size = 0.002 + 0.010 * f * flicker
	if not _is_locked and _state_time >= data.aim_tracking_lock_time:
		_is_locked = true
		var host := skimmer.get_parent_node_3d()
		SteelFx.glint(host, _charge.global_position, COLOR_ICE, 2.4, 0.2, 0.0)
		CentipedeFx.burst(host, _charge.global_position, CentipedeFx.SPARK, COLOR_CYAN, 8, 5.0, 0.22, 0.17, 0.0, Vector3.UP, 180.0)


func _update_glows(delta: float) -> void:
	# The wings drift through cobalt, cyan and violet like a soap film.
	var film := COLOR_COBALT.lerp(COLOR_CYAN, 0.5 + 0.5 * sin(_clock * 3.1)).lerp(COLOR_VIOLET, 0.35 + 0.35 * sin(_clock * 4.7 + 1.0))
	var shine := 0.5 + 0.2 * sin(_clock * 9.0)
	var light := 1.6
	match _state:
		&"Move_StrafeGlide":
			shine = 0.8 + 0.35 * sin(_clock * 14.0)
		&"Aim_LockWindup":
			shine = 0.6 + 0.5 * clampf(_state_time / skimmer.combat_data.aim_lock_duration, 0.0, 1.0)
			light = 2.0 + 4.0 * _state_time / skimmer.combat_data.aim_lock_duration
			film = film.lerp(COLOR_CYAN, 0.3)
		&"NeedleVolley_Fire":
			shine = 0.7 + 0.9 * _shot_flash
			light = 2.0 + 5.0 * _shot_flash
		&"StrafeDash_Burst", &"DiveSting_Melee":
			shine = 1.1
			light = 4.0
		&"Hit_React", &"Stagger_Flutter":
			shine = 1.3 if fmod(_clock, 0.17) < 0.05 else 0.05
			light = 0.4
		&"Death":
			shine = 1.2 * maxf(1.0 - _state_time * 3.0, 0.0)
			light = shine
	var follow := clampf(delta * 20.0, 0.0, 1.0)
	if _membrane != null:
		_membrane.emission = film
		_membrane.emission_energy_multiplier = lerpf(_membrane.emission_energy_multiplier, shine, follow)
	if _glow != null:
		_glow.emission_energy_multiplier = lerpf(_glow.emission_energy_multiplier, light, follow)


## Two light streaks drawn in the air by the wing tips.
func _update_streams() -> void:
	var fast := _state in [&"StrafeDash_Burst", &"DiveSting_Melee"]
	var flying := fast or (_state == &"Move_StrafeGlide" and skimmer.velocity.length() > 2.0)
	for i in _streams.size():
		var tip := Vector3(0.95 if i == 0 else -0.95, 1.1, -0.1)
		_streams[i].advance(skimmer.to_global(tip), flying, COLOR_CYAN if fast else COLOR_COBALT)


func _update_timed_puffs() -> void:
	var host := skimmer.get_parent()
	var ground := skimmer.global_position + Vector3(0.0, 0.08, 0.0)
	match _state:
		&"Idle_Hover", &"Move_StrafeGlide":
			_next_puff = _clock + (0.28 if _state == &"Idle_Hover" else 0.12)
			_sparkle(_wing_point(randi() % 4, randf_range(0.4, 1.0)), [COLOR_CYAN, COLOR_ICE, COLOR_VIOLET].pick_random())
		&"Aim_LockWindup":
			_next_puff = _clock + 0.07
			# Motes drawn into the needle.
			var offset := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0)).normalized() * 0.75
			CentipedeFx.burst(host, _charge.global_position + offset, CentipedeFx.SPARK, COLOR_CYAN, 2, 4.2, 0.18, 0.16, 0.0, -offset, 4.0)
		&"StrafeDash_Burst":
			_next_puff = _clock + 0.06
			CentipedeFx.burst(host, _wing_point(randi() % 4, 0.8), CentipedeFx.SHARD, [COLOR_COBALT, COLOR_CYAN].pick_random(), 2, 1.4, 0.45, 0.12, 5.0)
			CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_MIST, 1, 1.4, 0.4, 0.5, -0.5)
		&"Stagger_Flutter":
			_next_puff = _clock + 0.06
			CentipedeFx.burst(host, _wing_point(randi() % 4, randf_range(0.3, 1.0)), CentipedeFx.SHARD, [COLOR_COBALT, COLOR_CYAN, COLOR_ICE].pick_random(), 3, 0.9, 0.75, 0.23, 5.5)
			if randf() < 0.35:
				CentipedeFx.burst(host, _body_point(), CentipedeFx.SPARK, COLOR_AMBER, 4, 4.0, 0.22, 0.15, 9.0)
		&"Death":
			_next_puff = _clock + 0.07
			if not _has_crashed:
				# Smoke and sparks thrown off in a spiral as the body spins down.
				var turn := Vector3.RIGHT.rotated(Vector3.UP, _state_time * 16.0)
				var at := _body_point()
				CentipedeFx.burst(host, at, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.0, 0.7, 0.42, -0.8)
				CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_AMBER, 3, 5.0, 0.26, 0.17, 6.0, turn + Vector3.UP * 0.3, 14.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_puff = _clock
	_next_ghost = _clock
	_is_locked = false
	if to != &"NeedleVolley_Fire":
		_shot_flash = 0.0
	if to != &"DiveSting_Melee":
		_clear_sting_disc()


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := skimmer.get_parent_node_3d()
	if host == null:
		return
	var center := skimmer.global_position + Vector3(0.0, 1.1, 0.0)
	var ground := skimmer.global_position + Vector3(0.0, 0.08, 0.0)
	match event_name:
		&"skimmer_strafe_dash":
			var direction: Vector3 = payload["direction"]
			SteelFx.glint(host, center, COLOR_CYAN, 2.0, 0.16, 0.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_CYAN, 12, 9.0, 0.26, 0.24, 0.0, -direction, 24.0)
			CentipedeFx.dust_ring(host, ground, 0.35, COLOR_MIST, 8, 2.4, 0.5, 0.45)
		&"skimmer_dive_start":
			var direction: Vector3 = payload["direction"]
			_clear_sting_disc()
			var windup := skimmer.combat_data.dive_hitbox_start
			# The dive carries it forward, so the disc sits where the sting will land.
			_sting_disc = CentipedeFx.telegraph(host, ground + direction * 1.9, 0.95, windup, COLOR_DANGER)
			CentipedeFx.free_after(_sting_disc, windup + 0.04)
			SteelFx.glint(host, center + Vector3(0.0, 0.3, 0.0), COLOR_DANGER, 1.6, 0.16, 0.0)
		&"skimmer_dive_sting":
			var direction: Vector3 = payload["direction"]
			var at := center + direction * 1.0
			var near := SteelFx.toward_camera(host, at, 1.4)
			SteelFx.cut(host, near, direction, 3.0, 0.34, COLOR_CYAN, 0.2)
			CentipedeFx.slash(host, Transform3D(Basis.looking_at(direction), near - direction * 0.9), 0.75, 1.5, -65.0, 130.0, COLOR_CYAN, 0.2, 0.25)
			CentipedeFx.shockwave(host, ground + direction * 1.0, 1.3, COLOR_CYAN, 0.28)
			CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_CYAN, 10, 7.0, 0.24, 0.19, 5.0, direction + Vector3.UP * 0.4, 55.0)
			_trauma(0.07)
		&"skimmer_death":
			SteelFx.glint(host, center, COLOR_ICE, 3.4, 0.24, 0.0)
			# Stained glass: every wing bursts where it is.
			for i in WINGS.size():
				var outward := (_wing_point(i, 1.0) - center).normalized()
				CentipedeFx.burst(host, _wing_point(i, 0.55), CentipedeFx.SHARD, [COLOR_COBALT, COLOR_CYAN, COLOR_VIOLET, COLOR_TEAL][i], 8, 5.0, 0.95, 0.26, 7.0, outward + Vector3.UP * 0.7, 55.0)
			CentipedeFx.burst(host, center, CentipedeFx.SPARK, COLOR_CYAN, 12, 8.0, 0.32, 0.2, 4.0, Vector3.UP, 120.0)
			_trauma(0.12)


func _on_needle_fired(bolt: CyanNeedleProjectile) -> void:
	if bolt == null:
		return
	var host := skimmer.get_parent_node_3d()
	var direction := skimmer.get_locked_aim_direction()
	var muzzle := bolt.global_position
	_shot_flash = 1.0
	SteelFx.glint(host, muzzle, COLOR_CYAN, 1.8, 0.12, 45.0)
	SteelFx.cut(host, muzzle + direction * 0.5, direction, 1.7, 0.4, COLOR_CYAN, 0.12)
	CentipedeFx.burst(host, muzzle, CentipedeFx.SPARK, COLOR_ICE, 6, 7.5, 0.2, 0.17, 2.0, direction, 32.0)
	CentipedeFx.burst(host, muzzle, CentipedeFx.PUFF, COLOR_MIST, 2, 1.6, 0.3, 0.32, -0.6, -direction, 40.0)


func _on_sting_landed(target: Hurtbox3D, _hit_data: HitData) -> void:
	var host := skimmer.get_parent_node_3d()
	if host == null or target == null:
		return
	var at := SteelFx.toward_camera(host, target.global_position + Vector3(0.0, 1.0, 0.0), 1.4)
	SteelFx.glint(host, at, COLOR_ICE, 2.6, 0.2, 45.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_CYAN, 7, 5.0, 0.45, 0.16, 10.0)


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	var host := skimmer.get_parent_node_3d()
	if host == null:
		return
	var away := hit_data.knockback_direction if hit_data != null else skimmer.global_transform.basis.z
	var heavy := hit_data != null and hit_data.is_heavy()
	var at := _body_point()
	var spray := away + Vector3.UP * 0.4
	SteelFx.glint(host, at, COLOR_AMBER if heavy else COLOR_ICE, 2.2 if heavy else 1.4, 0.16, 20.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_COBALT, 9 if heavy else 4, 5.0, 0.55, 0.17, 10.0, spray, 50.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_CYAN, 10 if heavy else 6, 7.0, 0.24, 0.17, 7.0, spray, 45.0)


func _on_crashed() -> void:
	var host := skimmer.get_parent()
	var ground := skimmer.global_position + Vector3(0.0, 0.1, 0.0)
	CentipedeFx.dust_ring(host, ground, 0.35, COLOR_MIST, 9, 2.4, 0.55, 0.5)
	CentipedeFx.burst(host, ground, CentipedeFx.SPARK, COLOR_AMBER, 10, 5.5, 0.28, 0.17, 9.0)
	CentipedeFx.burst(host, ground, CentipedeFx.SHARD, COLOR_CYAN, 8, 3.2, 0.6, 0.15, 10.0)


func _body_point() -> Vector3:
	return _tail.global_position.lerp(_wing_point(0, 0.0), 0.75) if _tail != null else skimmer.global_position + Vector3(0.0, 1.1, 0.0)


## Point on one of the four wings; `along` runs from the root to the tip.
func _wing_point(index: int, along: float) -> Vector3:
	var wing := _wings[index]
	if wing == null:
		return skimmer.global_position + Vector3(0.0, 1.1, 0.0)
	return wing.global_transform * Vector3((-1.0 if WINGS[index].ends_with("L") else 1.0) * along, 0.02, 0.0)


func _sparkle(at: Vector3, color: Color) -> void:
	SteelFx.glint(skimmer.get_parent_node_3d(), at, color, randf_range(0.45, 0.8), 0.22, 0.0)


## Lays a flat unit plane along `direction`, from `start` to `end` metres away; UV.x runs along it.
func _place(plane: MeshInstance3D, from: Vector3, direction: Vector3, start: float, end: float, width: float) -> void:
	var along := direction * (end - start)
	plane.global_transform = Transform3D(Basis(along, Vector3.UP, direction.cross(Vector3.UP) * width), from + direction * (start + end) * 0.5)


func _make_plane() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	mi.mesh = plane
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	mi.visible = false
	add_child(mi)
	return mi


## Unit strip along X, bright in the middle and fading to both sides.
static func _soft_strip() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-0.5, 0.5]:
		for corner: Vector3 in [Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, side), Vector3(-0.5, 0, 0), Vector3(0.5, 0, side), Vector3(-0.5, 0, side)]:
			st.set_color(Color(1.0, 1.0, 1.0, 1.0 if corner.z == 0.0 else 0.0))
			st.add_vertex(corner)
	return st.commit()


func _clear_sting_disc() -> void:
	if is_instance_valid(_sting_disc):
		_sting_disc.queue_free()
	_sting_disc = null


func _exit_tree() -> void:
	_clear_sting_disc()


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copies of the wing and cyan light materials, so each Skimmer shimmers by itself.
func _collect_glows() -> void:
	for node in skimmer.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.contains("WingMembrane"):
				if _membrane == null:
					_membrane = mat.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(i, _membrane)
			elif mat.resource_name.contains("CyanGlow"):
				if _glow == null:
					_glow = mat.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(i, _glow)
