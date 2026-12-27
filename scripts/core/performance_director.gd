extends Node
## Global performance & Android optimization director (Autoload: PerformanceDirector).
## 1. Compiles the shaders of all effects behind the loading screen of a level (see ShaderWarmup), so that
##    mid-combat VFX / ceiling drops never trigger 1-second freezes.
## 2. Automatically tunes expensive mobile GPU settings (real-time directional shadows and
##    full-screen glow bloom) on Android while leaving Desktop/Web at full visual fidelity.
## 3. Provides smooth threaded async scene loading with the LoadingScreen so
##    heavy scenes (base_level, floor1_run, floor2_run, floor3_run) never freeze the main thread.

signal scene_load_started(scene_path: String)
signal scene_load_finished(scene_path: String)

## For text outside the UI theme, such as damage numbers. It includes the arrows and shapes a browser lacks.
const WORLD_FONT := "res://resources/ui/fonts/bold.tres"
const LOADING_SCREEN := "res://scenes/ui/screens/loading_screen.tscn"

var _loading_path: String = ""
var _loading_screen: LoadingScreen = null
var _perf_monitor: PerformanceMonitorOverlay = null
var _warming: bool = false
var _quiet: bool = false
## Scenes whose effects are ready.
var _warmed: Dictionary[String, bool] = {}


## Below-floor / pit / abyss meshes never cast visible shadows onto the playfield.
const NO_SHADOW_MESH_NAMES: Array[String] = ["Abyss", "Arena_Pit", "Arena_Grates"]
## On enemies composed of many rigid sub-meshes (40-100 bolts/rivets/trim), tiny pieces below this
## AABB size contribute no visible shadow but double draw calls.
const ENEMY_DETAIL_SHADOW_MIN_SIZE := 0.35
const ENEMY_DETAIL_MESH_THRESHOLD := 16


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ThemeDB.fallback_font = load(WORLD_FONT) as Font
	ThemeDB.get_default_theme().default_font = ThemeDB.fallback_font  # Label3D reads this one.
	_loading_screen = (load(LOADING_SCREEN) as PackedScene).instantiate() as LoadingScreen
	add_child(_loading_screen)
	GameSettings.load_once()
	_perf_monitor = PerformanceMonitorOverlay.new()
	_perf_monitor.name = "PerformanceMonitorOverlay"
	add_child(_perf_monitor)
	_perf_monitor.set_mode(GameSettings.perf_monitor_mode, false)

	if is_android_platform():
		get_tree().node_added.connect(_on_node_added_android)
		call_deferred(&"_tune_existing_tree_for_android")

	if DisplayServer.get_name() != "headless":
		get_tree().scene_changed.connect(_on_scene_changed)
	get_tree().node_added.connect(_on_node_added_optimize_shadows)
	call_deferred(&"_optimize_existing_shadows")


func is_android_platform() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"


## While effects are prepared the level stands still behind the loading screen, seen by another camera.
func is_preparing_effects() -> bool:
	return _warming


func is_loading() -> bool:
	return not _loading_path.is_empty()


func get_perf_monitor() -> PerformanceMonitorOverlay:
	return _perf_monitor


func cycle_perf_monitor() -> int:
	if _perf_monitor == null:
		return 0
	_perf_monitor.cycle_mode()
	return int(_perf_monitor.get_mode())


func set_perf_monitor_mode(mode_val: int) -> void:
	if _perf_monitor != null:
		_perf_monitor.set_mode(mode_val)


## Starts loading a scene on a background thread so a subsequent change_scene() is near-instant.
func preload_scene(scene_path: String) -> void:
	if scene_path.is_empty() or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(scene_path):
		return
	var status := ResourceLoader.load_threaded_get_status(scene_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED:
		return
	ResourceLoader.load_threaded_request(scene_path, "PackedScene")


## Loads target scene asynchronously using ResourceLoader.load_threaded_request
## with a loading screen (falls back to immediate change in headless mode).
func change_scene(scene_path: String) -> void:
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("PerformanceDirector: Invalid scene path '%s'" % scene_path)
		return
	if is_loading():
		return

	if DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file(scene_path)
		return

	# Fast path: if already preloaded in the background, switch immediately.
	if ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_LOADED:
		var ready_packed := ResourceLoader.load_threaded_get(scene_path) as PackedScene
		if ready_packed != null:
			scene_load_started.emit(scene_path)
			get_tree().change_scene_to_packed(ready_packed)
			scene_load_finished.emit(scene_path)
			return

	var err := ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	if err != OK:
		get_tree().change_scene_to_file(scene_path)
		return

	_loading_path = scene_path
	_loading_screen.show_for(scene_path)
	scene_load_started.emit(scene_path)


## For a cutscene that covers the switch itself: no loading screen. The level's effects are prepared on its next visit.
func change_scene_quietly(packed: PackedScene) -> void:
	_quiet = true
	get_tree().change_scene_to_packed(packed)


func _process(_delta: float) -> void:
	if _loading_path.is_empty():
		return

	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_loading_path, progress)
	if progress.size() > 0:
		_loading_screen.progress = clampf(float(progress[0]) * 100.0, 5.0, 100.0)

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var finished_path := _loading_path
		var packed := ResourceLoader.load_threaded_get(finished_path) as PackedScene
		_loading_path = ""
		if packed == null or DisplayServer.get_name() == "headless":
			_loading_screen.visible = false
		if packed != null and get_tree() != null:
			# The loading screen stays up until _on_scene_changed.
			get_tree().change_scene_to_packed(packed)
			scene_load_finished.emit(finished_path)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		var failed_path := _loading_path
		_loading_path = ""
		_loading_screen.visible = false
		if get_tree() != null:
			get_tree().change_scene_to_file(failed_path)


func _tune_existing_tree_for_android() -> void:
	if get_tree() == null or get_tree().root == null:
		return
	_tune_subtree_for_android(get_tree().root)


func _optimize_existing_shadows() -> void:
	if get_tree() == null or get_tree().root == null:
		return
	for node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		_on_node_added_optimize_shadows(node)


func _on_node_added_optimize_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and String(mi.name) in NO_SHADOW_MESH_NAMES:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif node is EnemyBase:
		call_deferred(&"_optimize_enemy_detail_shadows", node)


func _optimize_enemy_detail_shadows(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy):
		return
	var meshes := enemy.find_children("*", "MeshInstance3D", true, false)
	if meshes.size() <= ENEMY_DETAIL_MESH_THRESHOLD:
		return
	for node in meshes:
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var sz := mi.mesh.get_aabb().size
		if maxf(sz.x, maxf(sz.y, sz.z)) < ENEMY_DETAIL_SHADOW_MIN_SIZE:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


## The first visit to a level draws every effect once behind the loading screen (see ShaderWarmup). Otherwise
## the game stops for up to a second whenever an effect shows up for the first time, above all on phones.
func _on_scene_changed() -> void:
	var tree := get_tree()
	var scene := tree.current_scene
	var quiet := _quiet
	_quiet = false
	if scene == null or quiet or _warming or _warmed.has(scene.scene_file_path) or get_viewport().get_camera_3d() == null:
		if not _warming:
			_loading_screen.visible = false
		return
	_warming = true
	_warmed[scene.scene_file_path] = true
	_loading_screen.show_for(scene.scene_file_path)
	_loading_screen.message = "PREPARING EFFECTS"
	# Nothing may happen in the level meanwhile: pausing stops the nodes, the time scale stops the timers.
	var was_paused := tree.paused
	tree.paused = true
	TimeScaleCoordinator.request(&"shader_warmup", 0.0, 100)
	var warmup := ShaderWarmup.new()
	add_child(warmup)
	await warmup.run(func(done: float) -> void: _loading_screen.progress = done * 100.0)
	warmup.queue_free()
	TimeScaleCoordinator.release(&"shader_warmup")
	tree.paused = was_paused
	_warming = false
	_loading_screen.visible = false
