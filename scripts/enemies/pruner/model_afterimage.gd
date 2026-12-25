class_name ModelAfterimage
extends RefCounted
## Leaves glowing copies of a rigid-part model behind a fast enemy.
## Each copy is one merged mesh, so it costs a single draw call.

var _root: Node3D
var _parts: Array[MeshInstance3D] = []
var _vertices: Array[PackedVector3Array] = []
var _indices := PackedInt32Array()


## `skipped` lists name fragments of parts too small to matter in a silhouette.
func _init(model_root: Node3D, skipped: Array[String] = []) -> void:
	_root = model_root
	var base := 0
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or skipped.any(func(fragment: String) -> bool: return part.name.contains(fragment)):
			continue
		for surface in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			_parts.append(part)
			_vertices.append(vertices)
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				_indices.append(base + index)
			base += vertices.size()


## Freezes the current pose under `host` and fades it out over `life` seconds.
func spawn(host: Node, color: Color, life: float) -> MeshInstance3D:
	var to_local := _root.global_transform.affine_inverse()
	var merged := PackedVector3Array()
	for i in _parts.size():
		merged.append_array((to_local * _parts[i].global_transform) * _vertices[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = merged
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ghost := MeshInstance3D.new()
	ghost.mesh = mesh
	var mat := SteelFx.glow_material(color)
	ghost.material_override = mat
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(ghost)
	ghost.global_transform = _root.global_transform
	var tw := ghost.create_tween()
	tw.tween_property(mat, ^"albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(ghost.queue_free)
	return ghost

