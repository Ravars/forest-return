class_name HarvesterVacuumVFX
extends Node3D
## Dedicated GL-Compatibility procedural VFX controller for B1: The Harvester's
## Phase 2 Open Furnace Blast, Vacuum Pull (inward white-orange wind-lines + loose scrap debris
## + pulsing chest glow + inward floor vortex ring), and Furnace Slam radial fire-ring burst.

const COLOR_MOLTEN_ORANGE := Color(1.0, 0.301961, 0.0, 1.0) # #FF4D00
const COLOR_WHITE_HOT_GOLD := Color(1.0, 0.941176, 0.541176, 1.0) # #FFF08A
const COLOR_FLASH_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_SCRAP_IRON := Color(0.22, 0.2, 0.19, 1.0)

var _vacuum_active: bool = false
var _streak_timer: float = 0.0
var _vortex_timer: float = 0.0
var _rumble_timer: float = 0.0
var _pulse_time: float = 0.0

var _furnace_core_mesh: MeshInstance3D = null
var _furnace_core_mat: StandardMaterial3D = null
var _intake_cone_mesh: MeshInstance3D = null
var _intake_cone_mat: StandardMaterial3D = null
var _floor_vortex_ring: MeshInstance3D = null
var _floor_vortex_mat: StandardMaterial3D = null


func _ready() -> void:
	_build_persistent_vacuum_meshes()
	set_vacuum_active(false)


func _process(delta: float) -> void:
	if not _vacuum_active:
		return

	_pulse_time += delta
	_streak_timer += delta
	_vortex_timer += delta
	_rumble_timer += delta

	# Pulse chest furnace glow
	if _furnace_core_mesh != null:
		var pulse := 1.0 + sin(_pulse_time * 18.0) * 0.16
		_furnace_core_mesh.scale = Vector3(pulse, pulse, pulse)

	# Animate inward shrinking floor vortex ring (repeats every 0.42s)
	var cycle := fmod(_vortex_timer, 0.42) / 0.42
	if _floor_vortex_ring != null and _floor_vortex_mat != null:
		var ring_scale := lerpf(7.8, 1.1, cycle)
		_floor_vortex_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
		_floor_vortex_mat.albedo_color.a = sin(cycle * PI) * 0.65

	# Spawn inward white-orange wind streaks & loose scrap chunks toward the furnace chest
	if _streak_timer >= 0.065:
		_streak_timer = 0.0
		_spawn_inward_wind_streak()
		_spawn_inward_wind_streak()
		if randf() < 0.65:
			_spawn_inward_scrap_chunk()

	# Subtle continuous camera suction rumble
	if _rumble_timer >= 0.18:
		_rumble_timer = 0.0
		_add_camera_trauma(0.08)


func set_vacuum_active(active: bool) -> void:
	_vacuum_active = active
	_streak_timer = 0.0
	_vortex_timer = 0.0
	_rumble_timer = 0.0
	if _furnace_core_mesh != null:
		_furnace_core_mesh.visible = active
	if _intake_cone_mesh != null:
		_intake_cone_mesh.visible = active
	if _floor_vortex_ring != null:
		_floor_vortex_ring.visible = active


func is_vacuum_active() -> bool:
	return _vacuum_active


func play_open_furnace_blast() -> void:
	var host := _get_world_host()
	if host == null:
		return
	var root := Node3D.new()
	root.name = "HarvesterOpenFurnaceBlastVFX"
	host.add_child(root)
	root.global_position = global_position + Vector3(0.0, 1.4, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(COLOR_WHITE_HOT_GOLD.r, COLOR_WHITE_HOT_GOLD.g, COLOR_WHITE_HOT_GOLD.b, 0.85)
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.9
	sphere.height = 1.8
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.material = mat
	orb.mesh = sphere
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(orb)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(COLOR_MOLTEN_ORANGE.r, COLOR_MOLTEN_ORANGE.g, COLOR_MOLTEN_ORANGE.b, 0.85)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 1.15
	torus.rings = 24
	torus.ring_segments = 10
	torus.material = ring_mat
	ring.mesh = torus
	ring.position.y = -1.25
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(orb, "scale", Vector3(3.6, 3.6, 3.6), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_property(ring, "scale", Vector3(6.5, 1.0, 6.5), 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.42)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)
	_add_camera_trauma(0.32)


func play_furnace_slam_burst() -> void:
	var host := _get_world_host()
	if host == null:
		return
	var root := Node3D.new()
	root.name = "HarvesterFurnaceSlamVFX"
	host.add_child(root)
	root.global_position = global_position + Vector3(0.0, 0.14, 0.0)

	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.albedo_color = Color(COLOR_MOLTEN_ORANGE.r, COLOR_MOLTEN_ORANGE.g, COLOR_MOLTEN_ORANGE.b, 0.92)
	var outer_ring := MeshInstance3D.new()
	var outer_torus := TorusMesh.new()
	outer_torus.inner_radius = 0.72
	outer_torus.outer_radius = 1.05
	outer_torus.rings = 28
	outer_torus.ring_segments = 10
	outer_torus.material = outer_mat
	outer_ring.mesh = outer_torus
	outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer_ring)

	var inner_mat := StandardMaterial3D.new()
	inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inner_mat.albedo_color = Color(COLOR_WHITE_HOT_GOLD.r, COLOR_WHITE_HOT_GOLD.g, COLOR_WHITE_HOT_GOLD.b, 0.9)
	var inner_ring := MeshInstance3D.new()
	var inner_torus := TorusMesh.new()
	inner_torus.inner_radius = 0.55
	inner_torus.outer_radius = 0.85
	inner_torus.rings = 24
	inner_torus.ring_segments = 8
	inner_torus.material = inner_mat
	inner_ring.mesh = inner_torus
	inner_ring.position.y = 0.12
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner_ring)

	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(outer_ring, "scale", Vector3(4.6, 1.6, 4.6), 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(outer_mat, "albedo_color:a", 0.0, 0.34)
	tw.tween_property(inner_ring, "scale", Vector3(3.8, 1.3, 3.8), 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(inner_mat, "albedo_color:a", 0.0, 0.26)

	# 8 radial molten embers bursting outward
	for i in range(8):
		var ember := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.22, 0.22, 0.22)
		box.material = inner_mat
		ember.mesh = box
		ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ember)
		var angle := (TAU / 8.0) * float(i)
		var dest := Vector3(cos(angle) * 4.4, 0.75 + float(i % 2) * 0.45, sin(angle) * 4.4)
		tw.tween_property(ember, "position", dest, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)
	_add_camera_trauma(0.38)


func _build_persistent_vacuum_meshes() -> void:
	# 1. Blinding open furnace chest core glow
	_furnace_core_mat = StandardMaterial3D.new()
	_furnace_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_furnace_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_furnace_core_mat.albedo_color = Color(COLOR_WHITE_HOT_GOLD.r, COLOR_WHITE_HOT_GOLD.g, COLOR_WHITE_HOT_GOLD.b, 0.88)

	_furnace_core_mesh = MeshInstance3D.new()
	_furnace_core_mesh.name = "VacuumFurnaceCore"
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 0.72
	core_sphere.height = 1.44
	core_sphere.radial_segments = 14
	core_sphere.rings = 8
	core_sphere.material = _furnace_core_mat
	_furnace_core_mesh.mesh = core_sphere
	_furnace_core_mesh.position = Vector3(0.0, 1.55, -0.95)
	_furnace_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_furnace_core_mesh)

	# 2. Translucent suction intake cone projecting forward from the furnace
	_intake_cone_mat = StandardMaterial3D.new()
	_intake_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_intake_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_intake_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_intake_cone_mat.albedo_color = Color(COLOR_MOLTEN_ORANGE.r, COLOR_MOLTEN_ORANGE.g, COLOR_MOLTEN_ORANGE.b, 0.22)

	_intake_cone_mesh = MeshInstance3D.new()
	_intake_cone_mesh.name = "VacuumIntakeCone"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.55
	cone.bottom_radius = 3.2
	cone.height = 6.5
	cone.radial_segments = 18
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _intake_cone_mat
	_intake_cone_mesh.mesh = cone
	_intake_cone_mesh.position = Vector3(0.0, 1.25, -4.1)
	_intake_cone_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_intake_cone_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_intake_cone_mesh)

	# 3. Repeating inward-shrinking floor suction ring
	_floor_vortex_mat = StandardMaterial3D.new()
	_floor_vortex_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_floor_vortex_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_floor_vortex_mat.albedo_color = Color(COLOR_MOLTEN_ORANGE.r, COLOR_MOLTEN_ORANGE.g, COLOR_MOLTEN_ORANGE.b, 0.55)

	_floor_vortex_ring = MeshInstance3D.new()
	_floor_vortex_ring.name = "VacuumFloorVortexRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.04
	torus.rings = 32
	torus.ring_segments = 8
	torus.material = _floor_vortex_mat
	_floor_vortex_ring.mesh = torus
	_floor_vortex_ring.position = Vector3(0.0, 0.08, 0.0)
	_floor_vortex_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_vortex_ring)


func _spawn_inward_wind_streak() -> void:
	var host := _get_world_host()
	if host == null:
		return

	var angle := randf() * TAU
	var radius := randf_range(5.5, 9.5)
	var start_pos := global_position + Vector3(cos(angle) * radius, randf_range(0.35, 2.2), sin(angle) * radius)
	var end_pos := global_position + Vector3(0.0, 1.5, 0.0) - global_transform.basis.z.normalized() * 0.75

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var base_col := COLOR_WHITE_HOT_GOLD if randf() < 0.55 else COLOR_FLASH_WHITE
	mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.85)

	var streak := MeshInstance3D.new()
	streak.name = "VacuumWindLine"
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.07, randf_range(1.2, 2.1))
	box.material = mat
	streak.mesh = box
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(streak)
	streak.global_position = start_pos
	streak.look_at(end_pos, Vector3.UP)

	var dur := randf_range(0.24, 0.36)
	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(streak, "global_position", end_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(streak, "scale", Vector3(0.3, 0.3, 0.45), dur)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(streak):
			streak.queue_free()
	)


func _spawn_inward_scrap_chunk() -> void:
	var host := _get_world_host()
	if host == null:
		return

	var angle := randf() * TAU
	var radius := randf_range(4.8, 8.5)
	var start_pos := global_position + Vector3(cos(angle) * radius, randf_range(0.2, 1.0), sin(angle) * radius)
	var end_pos := global_position + Vector3(0.0, 1.5, 0.0) - global_transform.basis.z.normalized() * 0.75

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR_SCRAP_IRON if randf() < 0.6 else COLOR_MOLTEN_ORANGE

	var chunk := MeshInstance3D.new()
	chunk.name = "VacuumScrapDebris"
	var box := BoxMesh.new()
	var s := randf_range(0.14, 0.28)
	box.size = Vector3(s, s * 0.7, s * 1.2)
	box.material = mat
	chunk.mesh = box
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(chunk)
	chunk.global_position = start_pos

	var dur := randf_range(0.30, 0.44)
	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(chunk, "global_position", end_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(chunk, "rotation_degrees", Vector3(360.0, 270.0, 180.0), dur)
	tw.tween_property(chunk, "scale", Vector3(0.1, 0.1, 0.1), dur)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(chunk):
			chunk.queue_free()
	)


func _get_world_host() -> Node:
	if get_parent() != null and get_parent().get_parent() != null:
		return get_parent().get_parent()
	return get_parent()


func _add_camera_trauma(amount: float) -> void:
	if get_tree() == null:
		return
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)
