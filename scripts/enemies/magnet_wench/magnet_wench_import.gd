@tool
extends EditorScenePostImport
## The winch's paint is vertex colour times a small grime texture; the importer leaves the colour switched off.


func _post_import(scene: Node) -> Object:
	for found in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (found as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as BaseMaterial3D
			if mat != null:
				mat.vertex_color_use_as_albedo = true
	return scene
