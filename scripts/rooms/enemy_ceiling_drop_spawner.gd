class_name EnemyCeilingDropSpawner
extends Node
## Handles juicy, staggered enemy ceiling-drop spawns following VFXAndGameJuiceGuide.md.
## Phase 1: Floor danger ring (#FF2A5F) + growing shadow + vertical drop beam (#FF9E2C).
## Phase 2: Stretched ceiling fall with physics/AI paused & invulnerability.
## Phase 3: Squash-and-stretch landing, expanding amber/white shockwave, debris burst,
## camera micro-trauma, and enemy activation.

signal drop_started(landing_position: Vector3)
signal enemy_landed(enemy: EnemyBase)

const COLOR_DANGER_CRIMSON := Color("#FF2A5F")
const COLOR_SPARK_AMBER := Color("#FF9E2C")
const COLOR_FLASH_WHITE := Color("#FFFFFF")
const COLOR_SHADOW_DARK := Color(0.06, 0.05, 0.04, 0.65)
const COLOR_SCRAP_DUST := Color("#6E6556")

var _generation_id: int = 0
var _active_drops: int = 0
var _active_temp_nodes: Array[Node] = []


func get_active_drop_count() -> int:
	return _active_drops


func cancel_all() -> void:
	_generation_id += 1
	_active_drops = 0
	for n in _active_temp_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_active_temp_nodes.clear()


func spawn_with_ceiling_drop(
	parent: Node3D,
	enemy_scene: PackedScene,
	landing_pos: Vector3,
	entry: EnemyWaveEntry,
	initial_delay: float = 0.0
) -> void:
	if parent == null or enemy_scene == null or entry == null:
		return
	var gen := _generation_id
	_active_drops += 1
	_run_drop_sequence(gen, parent, enemy_scene, landing_pos, entry, initial_delay)


func _run_drop_sequence(
	gen: int,
	parent: Node3D,
	enemy_scene: PackedScene,
	landing_pos: Vector3,
	entry: EnemyWaveEntry,
	initial_delay: float
) -> void:
	var tree := get_tree()
	if tree == null:
		_finish_drop_counter(gen)
		return

	if initial_delay > 0.001:
		await tree.create_timer(initial_delay, false).timeout
		if not _is_valid_run(gen, parent):
			return

	drop_started.emit(landing_pos)

	# --- Phase 1: Floor Telegraph (Danger Ring + Growing Shadow + Drop Beam) ---
	var telegraph_root := _spawn_telegraph_vfx(parent, landing_pos, entry.telegraph_duration, entry.drop_height)
	await tree.create_timer(maxf(entry.telegraph_duration, 0.05), false).timeout
	if not _is_valid_run(gen, parent):
		if is_instance_valid(telegraph_root):
			telegraph_root.queue_free()
		return

	# --- Phase 2: Ceiling Fall ---
	var enemy := enemy_scene.instantiate() as EnemyBase
	if enemy == null:
		if is_instance_valid(telegraph_root):
			telegraph_root.queue_free()
		_finish_drop_counter(gen)
		return

	parent.add_child(enemy)
	enemy.global_position = landing_pos + Vector3(0.0, entry.drop_height, 0.0)
	enemy.set_physics_process(false)
	enemy.set_process(false)
	if enemy.hurtbox != null:
		enemy.hurtbox.invulnerable = true

	var base_visual_scale := Vector3.ONE
	if enemy.model_root != null:
		base_visual_scale = enemy.model_root.scale
		enemy.model_root.scale = Vector3(base_visual_scale.x * 0.82, base_visual_scale.y * 1.24, base_visual_scale.z * 0.82)

	var fall_tween := create_tween()
	fall_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall_tween.tween_property(enemy, "global_position", landing_pos, maxf(entry.drop_duration, 0.08))
	await fall_tween.finished

	if is_instance_valid(telegraph_root):
		telegraph_root.queue_free()

	if not _is_valid_run(gen, parent) or not is_instance_valid(enemy):
		if is_instance_valid(enemy):
			enemy.queue_free()
		return

	# --- Phase 3: Impact Juice & Activation ---
	enemy.global_position = landing_pos
	enemy.set_physics_process(true)
	enemy.set_process(true)
	if enemy.hurtbox != null:
		enemy.hurtbox.invulnerable = false
	enemy.start_state_delay(0.45)

	if enemy.model_root != null:
		enemy.model_root.scale = Vector3(base_visual_scale.x * 1.26, base_visual_scale.y * 0.72, base_visual_scale.z * 1.26)
		var squash_tween := enemy.create_tween()
		squash_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		squash_tween.tween_property(enemy.model_root, "scale", base_visual_scale, 0.18)

	_spawn_impact_vfx(parent, landing_pos)
	_apply_camera_impact_juice()

	_finish_drop_counter(gen)
	enemy_landed.emit(enemy)


## An ambush: the robot rides up through a FloorHatch instead of falling.
func spawn_from_floor(parent: Node3D, enemy_scene: PackedScene, at: Vector3, initial_delay: float, warning: float) -> void:
	if parent == null or enemy_scene == null:
		return
	_active_drops += 1
	_run_lift_sequence(_generation_id, parent, enemy_scene, at, initial_delay, warning)


func _run_lift_sequence(gen: int, parent: Node3D, enemy_scene: PackedScene, at: Vector3, initial_delay: float, warning: float) -> void:
	var tree := get_tree()
	if initial_delay > 0.001:
		await tree.create_timer(initial_delay, false).timeout
		if not _is_valid_run(gen, parent):
			return
	var hatch := FloorHatch.new()
	parent.add_child(hatch)
	hatch.global_position = at
	_active_temp_nodes.append(hatch)
	hatch.warn(warning)
	await tree.create_timer(warning, false).timeout
	if not _is_valid_run(gen, parent):
		return
	var enemy := enemy_scene.instantiate() as EnemyBase
	if enemy == null:
		hatch.queue_free()
		_finish_drop_counter(gen)
		return
	# Out of play until it is up: it neither acts, nor is hit, nor pushes anybody.
	var mode := enemy.process_mode
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.position = parent.to_local(at + Vector3.DOWN * FloorHatch.LIFT_DEPTH)
	parent.add_child(enemy)
	hatch.open()
	var rise := create_tween()
	rise.tween_interval(FloorHatch.OPEN_TIME * 0.6)
	rise.tween_property(enemy, ^"global_position", at, FloorHatch.RISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await rise.finished
	if not _is_valid_run(gen, parent) or not is_instance_valid(enemy):
		if is_instance_valid(enemy):
			enemy.queue_free()
		return
	enemy.global_position = at
	enemy.process_mode = mode
	enemy.start_state_delay(0.6)
	hatch.close()
	_spawn_impact_vfx(parent, at)
	_apply_camera_impact_juice()
	_finish_drop_counter(gen)
	enemy_landed.emit(enemy)


func _is_valid_run(gen: int, parent: Variant) -> bool:
	return gen == _generation_id and is_inside_tree() and is_instance_valid(parent)


func _finish_drop_counter(gen: int) -> void:
	if gen == _generation_id:
		_active_drops = maxi(_active_drops - 1, 0)


func _spawn_telegraph_vfx(parent: Node3D, pos: Vector3, duration: float, height: float) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "CeilingDropTelegraph"
	parent.add_child(root_node)
	root_node.global_position = pos
	_active_temp_nodes.append(root_node)

	# Shrinking Crimson danger ring (#FF2A5F)
	var ring := _make_torus(0.92, 1.08, COLOR_DANGER_CRIMSON, 0.75)
	ring.position.y = 0.05
	ring.scale = Vector3(1.5, 1.0, 1.5)
	root_node.add_child(ring)

	# Growing dark landing shadow disc
	var shadow := _make_disc(0.95, COLOR_SHADOW_DARK)
	shadow.position.y = 0.03
	shadow.scale = Vector3(0.25, 1.0, 0.25)
	root_node.add_child(shadow)

	# Vertical translucent amber drop chute beam (#FF9E2C)
	var beam := _make_pillar(0.18, height, COLOR_SPARK_AMBER, 0.24)
	beam.position.y = height * 0.5
	root_node.add_child(beam)

	var tw := root_node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(0.85, 1.0, 0.85), maxf(duration, 0.05)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(shadow, "scale", Vector3(1.1, 1.0, 1.1), maxf(duration, 0.05)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(beam, "scale", Vector3(0.45, 1.0, 0.45), maxf(duration, 0.05))
	return root_node


func _spawn_impact_vfx(parent: Node3D, pos: Vector3) -> void:
	var fx_root := Node3D.new()
	fx_root.name = "CeilingDropImpactVFX"
	parent.add_child(fx_root)
	fx_root.global_position = pos
	_active_temp_nodes.append(fx_root)

	# Expanding Spark Amber shockwave ring
	var amber_ring := _make_torus(0.8, 1.0, COLOR_SPARK_AMBER, 0.85)
	amber_ring.position.y = 0.06
	amber_ring.scale = Vector3(0.4, 1.0, 0.4)
	fx_root.add_child(amber_ring)

	# Crisp stark-white flash ring
	var flash_ring := _make_torus(0.85, 1.0, COLOR_FLASH_WHITE, 0.9)
	flash_ring.position.y = 0.08
	flash_ring.scale = Vector3(0.3, 1.0, 0.3)
	fx_root.add_child(flash_ring)

	var tw := fx_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(amber_ring, "scale", Vector3(2.1, 1.0, 2.1), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(amber_ring.material_override, "albedo_color:a", 0.0, 0.24)
	tw.tween_property(flash_ring, "scale", Vector3(1.5, 1.0, 1.5), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(flash_ring.material_override, "albedo_color:a", 0.0, 0.14)

	# Radial flying dust/scrap debris cubes
	for i in range(6):
		var angle := (TAU * float(i) / 6.0) + randf_range(-0.2, 0.2)
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var cube := MeshInstance3D.new()
		cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box := BoxMesh.new()
		var sz := randf_range(0.09, 0.16)
		box.size = Vector3(sz, sz, sz)
		cube.mesh = box
		cube.material_override = _make_unshaded_mat(COLOR_SCRAP_DUST if i % 2 == 0 else COLOR_SPARK_AMBER, 0.9)
		cube.position = Vector3(0.0, 0.12, 0.0)
		fx_root.add_child(cube)

		var target_pos := dir * randf_range(1.0, 1.9) + Vector3(0.0, randf_range(0.35, 0.85), 0.0)
		tw.tween_property(cube, "position", target_pos, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(cube, "scale", Vector3.ONE * 0.05, 0.26)

	tw.chain().tween_callback(fx_root.queue_free)


func _apply_camera_impact_juice() -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null:
		if cam.has_method(&"add_trauma"):
			cam.call(&"add_trauma", 0.18)
		if cam.has_method(&"punch"):
			cam.call(&"punch", Vector3.DOWN, 0.12)


func _make_torus(inner_r: float, outer_r: float, color: Color, alpha: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = inner_r
	torus.outer_radius = outer_r
	mi.mesh = torus
	mi.material_override = _make_unshaded_mat(color, alpha)
	return mi


func _make_disc(radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.02
	mi.mesh = cyl
	mi.material_override = _make_unshaded_mat(color, color.a)
	return mi


func _make_pillar(radius: float, height: float, color: Color, alpha: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.5
	cyl.bottom_radius = radius
	cyl.height = height
	mi.mesh = cyl
	mi.material_override = _make_unshaded_mat(color, alpha)
	return mi


func _make_unshaded_mat(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	return mat
