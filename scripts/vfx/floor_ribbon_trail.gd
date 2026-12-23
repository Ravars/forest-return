class_name FloorRibbonTrail
extends MeshInstance3D
## Glowing skid that follows a moving enemy along the floor and burns out from its tail.

const SHADER := preload("res://assets/vfx/enemies/shaders/fx_scrap_trail.gdshader")
const HEIGHT := 0.085

var max_points: int = 20
var head_width: float = 0.42
var tail_width: float = 0.12
var _path := PackedVector3Array()
var _ribbon := ImmediateMesh.new()


func _init(p_max_points: int = 20, p_head_width: float = 0.42) -> void:
	max_points = p_max_points
	head_width = p_head_width
	tail_width = p_head_width * 0.28
	mesh = _ribbon
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func _ready() -> void:
	global_transform = Transform3D.IDENTITY


## Call every frame; `emitting` extends the skid to `at`, otherwise it shortens.
func advance(at: Vector3, emitting: bool, color: Color) -> void:
	var point := at + Vector3(0.0, HEIGHT, 0.0)
	if emitting:
		if _path.is_empty() or _path[_path.size() - 1].distance_to(point) > 0.28:
			_path.append(point)
			if _path.size() > max_points:
				_path.remove_at(0)
	elif _path.is_empty():
		return
	else:
		_path.remove_at(0)
	_ribbon.clear_surfaces()
	var count := _path.size()
	if count < 2:
		return
	(material_override as ShaderMaterial).set_shader_parameter(&"color", color)
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(count):
		var f := float(i) / float(count - 1)
		var along := _path[mini(i + 1, count - 1)] - _path[maxi(i - 1, 0)]
		var side := Vector3(-along.z, 0.0, along.x).normalized() * lerpf(tail_width, head_width, f)
		_ribbon.surface_set_uv(Vector2(f, 0.0))
		_ribbon.surface_add_vertex(_path[i] - side)
		_ribbon.surface_set_uv(Vector2(f, 1.0))
		_ribbon.surface_add_vertex(_path[i] + side)
	_ribbon.surface_end()
