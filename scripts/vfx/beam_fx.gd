class_name BeamFx
extends RefCounted
## Shared beam and floor-strip shaders and unit strip mesh builder.
## Used by Floor 2 (ThornRailSight) and Floor 3 (LightPainter) without cross-floor coupling.

const BEAM_SHADER := preload("res://assets/vfx/enemies/shaders/fx_rail_beam.gdshader")
const FLOOR_SHADER := preload("res://assets/vfx/enemies/shaders/fx_rail_floor.gdshader")


## Unit strip from z 0 to -1; `crossed` adds an upright copy so the beam reads from any angle.
static func strip_mesh(crossed: bool) -> ArrayMesh:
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
