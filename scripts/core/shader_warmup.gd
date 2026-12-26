class_name ShaderWarmup
extends Node3D
## Draws every effect material once, far below the level, so that the driver compiles the shaders while the
## loading screen is up instead of in the middle of a fight. It has to run inside the real scene: its
## environment and sun decide which version of each shader is needed.

const SET_PATH := "res://resources/vfx/shader_warmup_set.tres"
## Out of reach of the level's own lamps.
const FAR_AWAY := Vector3(0.0, -3000.0, 0.0)
const MATERIALS_PER_FRAME_DESKTOP := 12
const MATERIALS_PER_FRAME_MOBILE := 2

## Kept for the whole session: a shader nobody uses any more is thrown away, and compiled again at its next use.
static var _set: ShaderWarmupSet
static var _shared_quad: QuadMesh


## Calls on_progress with 0..1 along the way.
func run(on_progress: Callable) -> void:
	if _set == null:
		_set = load(SET_PATH) as ShaderWarmupSet
	var viewport := get_viewport()
	var level_camera := viewport.get_camera_3d()
	if _set == null or level_camera == null:
		return
	global_position = FAR_AWAY
	var camera := Camera3D.new()
	camera.environment = level_camera.environment
	camera.attributes = level_camera.attributes
	camera.position = Vector3(0.0, 0.0, 6.0)
	add_child(camera)
	camera.make_current()
	# A shader has one version for surfaces near a lamp and another for the rest: left column dark, right column lit.
	var lamp := OmniLight3D.new()
	lamp.omni_range = 1.5
	lamp.position = Vector3(2.5, 0.0, 0.5)
	add_child(lamp)

	var jobs: Array[Callable] = [_text]
	for material in _set.mesh_materials:
		jobs.append(_mesh.bind(material))
	for material in _set.instanced_materials:
		jobs.append(_instanced.bind(material))
	var per_frame := MATERIALS_PER_FRAME_MOBILE if (OS.has_feature("mobile") or OS.has_feature("web")) else MATERIALS_PER_FRAME_DESKTOP
	var drawn: Array[Node] = []
	for i in jobs.size():
		for x: float in [-2.5, 2.5]:
			var node: Node3D = jobs[i].call()
			node.position = Vector3(x, 0.0, 0.0)
			add_child(node)
			drawn.append(node)
		if i % per_frame == per_frame - 1 or i == jobs.size() - 1:
			await RenderingServer.frame_post_draw
			on_progress.call(float(i + 1) / jobs.size())
			for node in drawn:
				node.queue_free()
			drawn.clear()
	if is_instance_valid(level_camera) and level_camera.is_inside_tree():
		level_camera.make_current()


func _mesh(material: Material) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = _quad()
	node.material_override = material
	return node


func _instanced(material: Material) -> Node3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _quad()
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	return node


## Damage numbers and world labels.
func _text() -> Node3D:
	var root := Node3D.new()
	for on_top: bool in [false, true]:
		var label := Label3D.new()
		label.text = "0"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = on_top
		root.add_child(label)
	return root


func _quad() -> Mesh:
	if _shared_quad == null:
		_shared_quad = QuadMesh.new()
		_shared_quad.size = Vector2(0.3, 0.3)
	return _shared_quad
