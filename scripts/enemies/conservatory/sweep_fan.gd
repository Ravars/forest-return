class_name SweepFan
extends MeshInstance3D
## Floor warning for anything that swings: a fan whose chevrons run the way it will go. Walls cut it short.

const SHADER := preload("res://assets/vfx/enemies/shaders/fx_sweep_fan.gdshader")

## More rays keep the chevrons straight on long fans.
var rays: int = 20
var _fan := ImmediateMesh.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	top_level = true
	mesh = _fan
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## From `start_angle` to `end_angle` (radians, left is positive) either side of `forward`.
func show_fan(by: Node3D, eye: Vector3, forward: Vector3, start_angle: float, end_angle: float, reach: float, progress: float, lock: float, color: Color) -> void:
	visible = true
	global_transform = Transform3D(Basis.IDENTITY, Vector3(eye.x, by.global_position.y + 0.075, eye.z))
	_material.set_shader_parameter(&"progress", progress)
	_material.set_shader_parameter(&"lock_amount", lock)
	_material.set_shader_parameter(&"color", color)
	_material.set_shader_parameter(&"head", 0.0)
	_fan.clear_surfaces()
	_fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := Vector3.ZERO
	for i in rays + 1:
		var f := float(i) / float(rays)
		var out := forward.rotated(Vector3.UP, lerpf(start_angle, end_angle, f))
		var tip := out * GlassLight.get_free_length(by, eye, out, reach)
		if i > 0:
			var before := float(i - 1) / float(rays)
			for corner: Array in [[Vector3.ZERO, Vector2((f + before) * 0.5, 0.0)], [last, Vector2(before, 1.0)], [tip, Vector2(f, 1.0)]]:
				_fan.surface_set_uv(corner[1])
				_fan.surface_add_vertex(corner[0])
		last = tip
	_fan.surface_end()


func set_head(value: float) -> void:
	_material.set_shader_parameter(&"head", value)


func clear() -> void:
	visible = false
