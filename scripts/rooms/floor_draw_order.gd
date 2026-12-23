class_name FloorDrawOrder
extends RefCounted
## See-through floor pieces (glass walkways, water trenches) sort by distance like any other
## transparent surface and could cover the danger markers drawn just above them.
## This makes them draw before every other transparent surface.

const FLOOR_MATERIALS: Array[String] = ["FloorGlass", "FloorWater"]


static func apply(room: Node) -> void:
	if room == null:
		return
	for node in room.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i)
			if mat == null:
				continue
			for key in FLOOR_MATERIALS:
				if mat.resource_name.contains(key):
					mat.render_priority = -1
