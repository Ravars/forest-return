extends Node
## Global performance & Android optimization director (Autoload: PerformanceDirector).
## 1. Pre-warms common GL Compatibility (OpenGL ES 3) StandardMaterial3D shader variants
##    on startup so mid-combat VFX / ceiling drops never trigger 1-second shader compile freezes.
## 2. Automatically tunes expensive mobile GPU settings (real-time directional shadows and
##    full-screen glow bloom) on Android while leaving Desktop/Web at full visual fidelity.
## 3. Provides smooth threaded async scene loading with a lightweight loading overlay so
##    heavy scenes (base_level, floor1_run, floor2_run, floor3_run) never freeze the main thread.

signal scene_load_started(scene_path: String)
signal scene_load_finished(scene_path: String)

## Arrows and shapes the built-in font lacks. A browser has no system font to borrow them from.
const SYMBOL_FONT := "res://assets/ui/fonts/ui_symbols.ttf"

var _loading_path: String = ""
var _loading_layer: CanvasLayer = null
var _loading_bar: ProgressBar = null
var _loading_label: Label = null
var _warmup_done: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ThemeDB.fallback_font.fallbacks = [load(SYMBOL_FONT) as Font]
	_build_loading_overlay()

	if is_android_platform():
		get_tree().node_added.connect(_on_node_added_android)
		call_deferred(&"_tune_existing_tree_for_android")

	# Warm up OpenGL ES 3 shader permutations on non-headless builds.
	if DisplayServer.get_name() != "headless":
		call_deferred(&"_run_shader_warmup")


func is_android_platform() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"


func is_loading() -> bool:
	return not _loading_path.is_empty()


## Loads target scene asynchronously using ResourceLoader.load_threaded_request
## with a smooth loading overlay (falls back to immediate change in headless mode).
func change_scene(scene_path: String) -> void:
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("PerformanceDirector: Invalid scene path '%s'" % scene_path)
		return
	if is_loading():
		return

	if DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file(scene_path)
		return

	var err := ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	if err != OK:
		get_tree().change_scene_to_file(scene_path)
		return

	_loading_path = scene_path
	_show_loading_overlay(scene_path)
	scene_load_started.emit(scene_path)


func _process(_delta: float) -> void:
	if _loading_path.is_empty():
		return

	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_loading_path, progress)
	if progress.size() > 0 and _loading_bar != null:
		_loading_bar.value = clampf(float(progress[0]) * 100.0, 5.0, 100.0)

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var finished_path := _loading_path
		var packed := ResourceLoader.load_threaded_get(finished_path) as PackedScene
		_loading_path = ""
		_hide_loading_overlay()
		if packed != null and get_tree() != null:
			get_tree().change_scene_to_packed(packed)
			scene_load_finished.emit(finished_path)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		var failed_path := _loading_path
		_loading_path = ""
		_hide_loading_overlay()
		if get_tree() != null:
			get_tree().change_scene_to_file(failed_path)


func _tune_existing_tree_for_android() -> void:
	if get_tree() == null or get_tree().root == null:
		return
	_tune_subtree_for_android(get_tree().root)


func _tune_subtree_for_android(node: Node) -> void:
	_on_node_added_android(node)
	for child in node.get_children():
		_tune_subtree_for_android(child)


func _on_node_added_android(node: Node) -> void:
	if node is DirectionalLight3D:
		# Real-time directional shadows over 1,000+ modular meshes double draw calls on mobile GPUs.
		(node as DirectionalLight3D).shadow_enabled = false
	elif node is OmniLight3D:
		(node as OmniLight3D).shadow_enabled = false
	elif node is SpotLight3D:
		(node as SpotLight3D).shadow_enabled = false
	elif node is WorldEnvironment:
		var env := (node as WorldEnvironment).environment
		if env != null:
			env.glow_enabled = false


## Pre-compiles the most common procedural VFX & gameplay StandardMaterial3D shader variants
## during startup so first-time combat effects don't stall the OpenGL ES 3 driver mid-fight.
func _run_shader_warmup() -> void:
	if _warmup_done or get_tree() == null or get_tree().root == null:
		return
	_warmup_done = true

	var warmup_root := Node3D.new()
	warmup_root.name = "ShaderWarmupRig"
	get_tree().root.add_child(warmup_root)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, -500.0, 3.0)
	cam.current = false
	warmup_root.add_child(cam)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)

	var variants: Array[StandardMaterial3D] = []

	# 1. Unshaded alpha-transparent (shockwaves, rings, telegraph discs)
	var m_unshaded_alpha := StandardMaterial3D.new()
	m_unshaded_alpha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_unshaded_alpha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_unshaded_alpha.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_unshaded_alpha.albedo_color = Color(1.0, 0.8, 0.3, 0.5)
	variants.append(m_unshaded_alpha)

	# 2. Unshaded additive (sparks, swing arcs, drop beams)
	var m_unshaded_add := StandardMaterial3D.new()
	m_unshaded_add.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_unshaded_add.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_unshaded_add.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_unshaded_add.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_unshaded_add.albedo_color = Color(0.4, 1.0, 0.9, 0.6)
	variants.append(m_unshaded_add)

	# 3. Shaded emissive opaque (projectiles, glowing hazards, beacons)
	var m_emissive_opaque := StandardMaterial3D.new()
	m_emissive_opaque.emission_enabled = true
	m_emissive_opaque.emission = Color(0.3, 1.0, 0.5)
	m_emissive_opaque.emission_energy_multiplier = 2.0
	variants.append(m_emissive_opaque)

	# 4. Shaded emissive transparent (acid pools, mist zones, vacuum cone)
	var m_emissive_alpha := StandardMaterial3D.new()
	m_emissive_alpha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_emissive_alpha.emission_enabled = true
	m_emissive_alpha.emission = Color(1.0, 0.4, 0.2)
	m_emissive_alpha.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_emissive_alpha.albedo_color = Color(1.0, 0.4, 0.2, 0.45)
	variants.append(m_emissive_alpha)

	# 5. Unshaded opaque (hit flash / debris)
	var m_unshaded_opaque := StandardMaterial3D.new()
	m_unshaded_opaque.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_unshaded_opaque.albedo_color = Color.WHITE
	variants.append(m_unshaded_opaque)

	for i in variants.size():
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = variants[i]
		mi.position = Vector3(-0.4 + float(i) * 0.2, -500.0, 0.0)
		warmup_root.add_child(mi)

	# Keep alive for 3 rendered frames so the driver compiles them, then free cleanly.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(warmup_root):
		warmup_root.queue_free()


func _build_loading_overlay() -> void:
	_loading_layer = CanvasLayer.new()
	_loading_layer.name = "AsyncLoadingOverlay"
	_loading_layer.layer = 100
	_loading_layer.visible = false
	add_child(_loading_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.075, 0.068, 0.96)
	_loading_layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(460, 88)
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	_loading_label = Label.new()
	_loading_label.text = "LOADING..."
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 22)
	_loading_label.add_theme_color_override("font_color", Color(0.91, 0.68, 0.28, 1.0))
	vbox.add_child(_loading_label)

	_loading_bar = ProgressBar.new()
	_loading_bar.custom_minimum_size = Vector2(460, 22)
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.value = 10.0
	_loading_bar.show_percentage = false
	vbox.add_child(_loading_bar)


func _show_loading_overlay(scene_path: String) -> void:
	if _loading_layer == null:
		return
	var pretty := "LOADING..."
	if scene_path.contains("base_level"):
		pretty = "RETURNING TO MOTHER TREE..."
	elif scene_path.contains("floor1_boss"):
		pretty = "ENTERING FLOOR 1 BOSS..."
	elif scene_path.contains("floor1_run"):
		pretty = "ENTERING FLOOR 1: THE TRASHBIN..."
	elif scene_path.contains("floor2_boss"):
		pretty = "ENTERING FLOOR 2 BOSS..."
	elif scene_path.contains("floor2_run"):
		pretty = "ENTERING FLOOR 2: HYDROPONICS..."
	elif scene_path.contains("floor3_boss"):
		pretty = "ENTERING FLOOR 3 BOSS..."
	elif scene_path.contains("floor3_run"):
		pretty = "ENTERING FLOOR 3: THE CONSERVATORY..."
	elif scene_path.contains("main_menu"):
		pretty = "RETURNING TO MENU..."
	_loading_label.text = pretty
	_loading_bar.value = 10.0
	_loading_layer.visible = true


func _hide_loading_overlay() -> void:
	if _loading_layer != null:
		_loading_layer.visible = false
