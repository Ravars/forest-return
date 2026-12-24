class_name LightPainter
extends Node3D
## Draws GlassLight stretches: a strip of light in the air and its exact width on the floor.

const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2442")
const COLOR_GOLD := Color("#FFD24A")

var _beams: Array[MeshInstance3D] = []
var _floors: Array[MeshInstance3D] = []


func _init() -> void:
	top_level = true


## `lock` 0 is a thin aiming line, 1 the burning beam.
func paint(stretches: Array[GlassLight.Stretch], floor_y: float, color: Color, half_width: float, progress: float, lock: float) -> void:
	visible = true
	while _beams.size() < stretches.size():
		_beams.append(_make_strip(true, ThornRailSight.BEAM_SHADER))
		_floors.append(_make_strip(false, ThornRailSight.FLOOR_SHADER))
	for i in _beams.size():
		var used := i < stretches.size() and stretches[i].length > 0.15
		_beams[i].visible = used
		_floors[i].visible = used
		if not used:
			continue
		var stretch := stretches[i]
		var tint := COLOR_GOLD if stretch.is_players else color
		var aim := Basis.looking_at(stretch.direction)
		var thickness := lerpf(0.34, half_width * 2.9, lock)
		_beams[i].global_transform = Transform3D(aim, stretch.from)
		_beams[i].scale = Vector3(thickness, thickness, stretch.length)
		_floors[i].global_transform = Transform3D(aim, Vector3(stretch.from.x, floor_y + 0.07, stretch.from.z))
		_floors[i].scale = Vector3(half_width * 2.0, 1.0, stretch.length)
		for strip: MeshInstance3D in [_beams[i], _floors[i]]:
			var mat := strip.material_override as ShaderMaterial
			mat.set_shader_parameter(&"color", tint)
			mat.set_shader_parameter(&"path_length", stretch.length)
			mat.set_shader_parameter(&"lock_amount", lock)
		(_floors[i].material_override as ShaderMaterial).set_shader_parameter(&"progress", progress)


func clear() -> void:
	visible = false


func _make_strip(crossed: bool, shader: Shader) -> MeshInstance3D:
	var strip := MeshInstance3D.new()
	strip.mesh = ThornRailSight._strip_mesh(crossed)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	strip.material_override = mat
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	return strip
