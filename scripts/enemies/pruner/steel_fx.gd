class_name SteelFx
extends RefCounted
## Sharp additive light shapes: four-point glints and razor cuts.
## Used by the Pruner and the Glasswing Skimmer. Every call spawns one self-freeing node under `host`.


## Additive, tinted by vertex colour. Same settings as the spark material, so no new shader has to compile.
static func glow_material(color: Color = Color.WHITE) -> StandardMaterial3D:
	var mat := CentipedeFx.particle_material(CentipedeFx.SPARK, true, true).duplicate() as StandardMaterial3D
	mat.albedo_texture = null
	mat.albedo_color = color
	return mat


## Metallic glint cross that faces the camera, snaps open and closes again.
static func glint(host: Node3D, at: Vector3, color: Color, size: float, life: float = 0.16, roll_degrees: float = 45.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var out := Vector3.UP.rotated(Vector3.BACK, TAU * i / 4.0)
		var next := Vector3.UP.rotated(Vector3.BACK, TAU * (i + 1) / 4.0)
		var waist := (out + next).normalized() * 0.09
		for tip: Vector3 in [out, next]:
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3.ZERO)
			st.set_color(Color(color, 0.8))
			st.add_vertex(waist * size * 0.5)
			st.set_color(Color(color, 0.3))
			st.add_vertex(tip * size * 0.5)
	var mi := _shape(host, st.commit(), at)
	var camera := host.get_viewport().get_camera_3d()
	var facing := camera.global_transform.basis if camera != null else Basis.IDENTITY
	mi.global_transform = Transform3D(facing * Basis(Vector3.BACK, deg_to_rad(roll_degrees)), toward_camera(host, at, 0.6))
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, ^"scale", Vector3.ONE, life * 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, ^"scale", Vector3.ONE * 0.05, life * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


## Long razor-thin cut lying flat, centred on `at` and running along `along`. White-hot spine, coloured edges.
static func cut(host: Node3D, at: Vector3, along: Vector3, length: float, width: float, color: Color, life: float) -> void:
	var side := along.cross(Vector3.UP).normalized() * width * 0.5
	var reach := along.normalized() * length * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn: float in [1.0, -1.0]:
		# The hot spine, then a wider coloured blade around it.
		for layer: Array in [[side * 0.35, Color.WHITE, 0.9], [side, color, 1.0]]:
			var half: Vector3 = layer[0] * turn
			for corner: Vector3 in [-reach * layer[2], half, reach * layer[2]]:
				st.set_color(layer[1])
				st.add_vertex(corner)
	var mi := _shape(host, st.commit(), at)
	var mat := mi.material_override as StandardMaterial3D
	mi.scale = Vector3.ONE * 0.45
	var tw := mi.create_tween()
	tw.tween_property(mi, ^"scale", Vector3.ONE, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, ^"albedo_color:a", 0.0, maxf(life - 0.05, 0.02)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


## Same place on screen, but `distance` nearer to the camera, so a big player model does not hide it.
static func toward_camera(host: Node3D, at: Vector3, distance: float) -> Vector3:
	var camera := host.get_viewport().get_camera_3d()
	return at if camera == null else at.move_toward(camera.global_position, distance)


static func _shape(host: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = glow_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = at
	return mi
