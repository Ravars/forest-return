class_name ThornRailSight
extends Node3D
## Visuals of the railshot: tracking laser, floor strip and impact glow. Points along local -Z.

const COLOR := Color("#FF2442")
const BEAM_SHADER := preload("res://assets/vfx/enemies/shaders/fx_rail_beam.gdshader")
const FLOOR_SHADER := preload("res://assets/vfx/enemies/shaders/fx_rail_floor.gdshader")
const BEAM_WIDTH := 0.34

var _beam: MeshInstance3D
var _floor: MeshInstance3D
var _dot: MeshInstance3D
var _beam_material: ShaderMaterial
var _floor_material: ShaderMaterial
## Strips for the stretches after a bounce: beam and floor in turn, made when first needed.
var _bounce_strips: Array[MeshInstance3D] = []


func setup(half_width: float) -> void:
	_beam_material = _make_material(BEAM_SHADER)
	_beam = _make_mesh(_strip_mesh(true), _beam_material)
	_beam.scale = Vector3(BEAM_WIDTH, BEAM_WIDTH, 1.0)
	_floor_material = _make_material(FLOOR_SHADER)
	_floor = _make_mesh(_strip_mesh(false), _floor_material)
	_floor.scale = Vector3(half_width * 2.0, 1.0, 1.0)
	_dot = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.55
	quad.material = CentipedeFx.particle_material(CentipedeFx.GLOW, true)
	_dot.mesh = quad
	_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dot)
	visible = false


## `floor_drop` is how far the floor lies below this node; the floor strip starts `floor_back`
## behind the muzzle, because the shot also hits whoever stands inside the barrel.
func show_line(length: float, floor_drop: float, floor_back: float) -> void:
	visible = true
	_beam.scale.z = length
	_floor.scale.z = length + floor_back
	_floor.position = Vector3(0.0, 0.06 - floor_drop, floor_back)
	_dot.position = Vector3(0.0, 0.0, -length + 0.05)
	_beam_material.set_shader_parameter(&"path_length", length)
	_floor_material.set_shader_parameter(&"path_length", length + floor_back)


## Draws a whole path. The first stretch begins at the shooter's body, `skipped` before this node.
func show_path(legs: Array[MirrorPath.Leg], floor_drop: float, floor_back: float, skipped: float, color: Color = COLOR) -> void:
	show_line(maxf(legs[0].length - skipped, 0.2), floor_drop, floor_back)
	_beam_material.set_shader_parameter(&"color", color)
	_floor_material.set_shader_parameter(&"color", color)
	while _bounce_strips.size() < (legs.size() - 1) * 2:
		_bounce_strips.append(_make_mesh(_strip_mesh(true), _make_material(BEAM_SHADER)))
		_bounce_strips.append(_make_mesh(_strip_mesh(false), _make_material(FLOOR_SHADER)))
	for i in _bounce_strips.size():
		var strip := _bounce_strips[i]
		@warning_ignore("integer_division")
		var number := i / 2 + 1
		strip.visible = number < legs.size()
		if not strip.visible:
			continue
		var leg := legs[number]
		var is_floor := i % 2 == 1
		strip.top_level = true
		strip.global_transform = Transform3D(Basis.looking_at(leg.direction), leg.from + Vector3.DOWN * (floor_drop - 0.07 if is_floor else 0.0))
		strip.scale = Vector3(_floor.scale.x if is_floor else BEAM_WIDTH, 1.0 if is_floor else BEAM_WIDTH, leg.length)
		var mat := strip.material_override as ShaderMaterial
		mat.set_shader_parameter(&"color", MirrorLilyVfx.COLOR_GOLD if leg.is_players else color)
		mat.set_shader_parameter(&"path_length", leg.length)


func set_progress(track: float, lock_amount: float) -> void:
	_beam_material.set_shader_parameter(&"lock_amount", lock_amount)
	_floor_material.set_shader_parameter(&"lock_amount", lock_amount)
	_floor_material.set_shader_parameter(&"progress", track)
	_floor_material.set_shader_parameter(&"alpha", lerpf(0.45, 1.0, maxf(track, lock_amount)))
	for strip in _bounce_strips:
		var mat := strip.material_override as ShaderMaterial
		mat.set_shader_parameter(&"lock_amount", lock_amount)
		if mat.shader == FLOOR_SHADER:
			mat.set_shader_parameter(&"progress", track)
			mat.set_shader_parameter(&"alpha", lerpf(0.45, 1.0, maxf(track, lock_amount)))


func hide_line() -> void:
	visible = false


## Detached, self-freeing beam for the shot itself.
static func fire_beam(host: Node, from: Vector3, direction: Vector3, length: float, color: Color = COLOR, width: float = 1.05) -> void:
	var mat := _make_material(BEAM_SHADER)
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"lock_amount", 1.0)
	mat.set_shader_parameter(&"path_length", length)
	var beam := MeshInstance3D.new()
	beam.mesh = _strip_mesh(true)
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(beam)
	beam.global_transform = Transform3D(Basis.looking_at(direction), from)
	beam.scale = Vector3(width, width, length)
	CentipedeFx.animate(beam, &"t", 0.0, 1.0, 0.34, true)


static func _make_material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"color", COLOR)
	return mat


func _make_mesh(mesh: Mesh, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Unit strip from z 0 to -1; `crossed` adds an upright copy so the beam reads from any angle.
static func _strip_mesh(crossed: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in ([Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.5, 0.0)] if crossed else [Vector3(0.5, 0.0, 0.0)]):
		var corners: Array[Vector3] = [-side, side, side + Vector3.FORWARD, -side + Vector3.FORWARD]
		var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[i])
			st.add_vertex(corners[i])
	return st.commit()
