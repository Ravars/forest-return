class_name BarkGolemCrater
extends Node3D
## What the overhead slam leaves behind for a moment: a cracked floor with sap glowing in it, and rows of roots
## that shoot up along the splinter fan. Looks only. Faces -Z, frees itself.

const HOLD_TIME := 1.1
const FADE_TIME := 0.7
const ROOT_ROWS: Array[Vector3] = [Vector3(2.35, 4, 1.25), Vector3(3.35, 5, 1.0)] ## x distance, y roots in the row, z height
const FAN_HALF_ANGLE := deg_to_rad(40.0)

static var _crack_mesh: ArrayMesh
static var _row_meshes: Array[ArrayMesh] = []

var _dark: StandardMaterial3D
var _sap: StandardMaterial3D


static func open(host: Node, at: Vector3, forward: Vector3) -> BarkGolemCrater:
	var crater := BarkGolemCrater.new()
	crater.name = "BarkGolemCrater"
	host.add_child(crater)
	crater.global_transform = Transform3D(Basis.looking_at(forward), at)
	return crater


func _ready() -> void:
	if _crack_mesh == null:
		_crack_mesh = _build_cracks()
		for row in ROOT_ROWS:
			_row_meshes.append(_build_root_row(row))
	_dark = _flat_material(Color("#1A1511"))
	_sap = _flat_material(Color("#FF8C1A"))
	var cracks := MeshInstance3D.new()
	cracks.mesh = _crack_mesh
	cracks.set_surface_override_material(0, _dark)
	cracks.set_surface_override_material(1, _sap)
	cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cracks.position = Vector3(0.0, 0.06, -1.75)
	cracks.scale = Vector3(0.35, 1.0, 0.35)
	add_child(cracks)
	var tw := create_tween()
	tw.tween_property(cracks, ^"scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_sap, ^"albedo_color", Color("#7A3A0C"), HOLD_TIME).set_delay(0.12)
	tw.tween_property(_dark, ^"albedo_color:a", 0.0, FADE_TIME)
	tw.parallel().tween_property(_sap, ^"albedo_color:a", 0.0, FADE_TIME * 0.6)
	tw.tween_callback(queue_free)
	for i in range(_row_meshes.size()):
		_raise_row(_row_meshes[i], 0.045 * i)


func _raise_row(mesh: ArrayMesh, delay: float) -> void:
	var row := MeshInstance3D.new()
	row.mesh = mesh
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	row.scale = Vector3(1.0, 0.01, 1.0)
	add_child(row)
	var tw := row.create_tween()
	tw.tween_interval(delay + 0.001)
	tw.tween_property(row, ^"scale:y", 1.0, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.36)
	tw.tween_property(row, ^"scale:y", 0.01, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(row.queue_free)


static func _flat_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat


## Surface 0: torn hole and jagged cracks. Surface 1: the thinner sap line inside each crack.
static func _build_cracks() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var dark := SurfaceTool.new()
	var sap := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	sap.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ARMS := 11
	var rim := PackedVector3Array()
	for i in range(ARMS * 2):
		var a := TAU * i / (ARMS * 2.0)
		rim.append(Vector3(sin(a), 0.0, -cos(a)) * (rng.randf_range(0.62, 0.80) if i % 2 == 0 else rng.randf_range(0.36, 0.5)))
	for i in range(rim.size()):
		for corner: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % rim.size()]]:
			dark.add_vertex(corner)
	for i in range(ARMS):
		var a := TAU * i / float(ARMS)
		# Longer towards the player's side (-Z).
		var length := rng.randf_range(1.25, 1.7) + 0.9 * maxf(cos(a), 0.0)
		var path := PackedVector3Array()
		for k in range(6):
			var bend := a + rng.randf_range(-0.16, 0.16) * (1.0 if k > 0 else 0.0)
			path.append(Vector3(sin(bend), 0.0, -cos(bend)) * lerpf(0.3, length, k / 5.0))
		_strip(dark, path, 0.15, 0.0)
		_strip(sap, path, 0.062, 0.012)
	var mesh := dark.commit()
	return sap.commit(mesh)


static func _strip(st: SurfaceTool, path: PackedVector3Array, width: float, height: float) -> void:
	var last_left := Vector3.ZERO
	var last_right := Vector3.ZERO
	for i in range(path.size()):
		var along := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side := Vector3(-along.z, 0.0, along.x).normalized() * width * (1.0 - i / float(path.size() - 1))
		var left := path[i] - side + Vector3(0.0, height, 0.0)
		var right := path[i] + side + Vector3(0.0, height, 0.0)
		if i > 0:
			for corner: Vector3 in [last_left, last_right, right, last_left, right, left]:
				st.add_vertex(corner)
		last_left = left
		last_right = right


## One arc of the fan as a single mesh: bent, tapering roots leaning away from the golem.
static func _build_root_row(row: Vector3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(row.x * 10.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 5
	const RINGS := 5
	var count := int(row.y)
	for r in range(count):
		var a := lerpf(-FAN_HALF_ANGLE, FAN_HALF_ANGLE, r / float(count - 1)) + rng.randf_range(-0.06, 0.06)
		var out := Vector3(sin(a), 0.0, -cos(a))
		var foot := out * (row.x + rng.randf_range(-0.25, 0.25))
		var height := row.z * rng.randf_range(0.75, 1.2)
		var twist := rng.randf_range(-0.25, 0.25)
		var side := out.cross(Vector3.UP)
		var rings: Array[PackedVector3Array] = []
		for k in range(RINGS):
			var t := k / float(RINGS - 1)
			var center := foot + out * (t * t * height * 0.55) + side * (twist * sin(t * 4.0)) + Vector3(0.0, height * t, 0.0)
			var ring := PackedVector3Array()
			for s in range(SIDES):
				var q := TAU * s / float(SIDES) + t * 1.4
				ring.append(center + (side * cos(q) + out * sin(q)) * (0.17 + height * 0.08) * (1.0 - t * 0.96))
			rings.append(ring)
		for k in range(RINGS - 1):
			for s in range(SIDES):
				var n := (s + 1) % SIDES
				var tone := Color("#6E4B30") if s % 2 == 0 else Color("#3A2415")
				if k == RINGS - 2:
					tone = Color("#8F6D48")
				for corner: Vector3 in [rings[k][s], rings[k][n], rings[k + 1][n], rings[k][s], rings[k + 1][n], rings[k + 1][s]]:
					st.set_smooth_group(-1)
					st.set_color(tone)
					st.add_vertex(corner)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, BarkGolemDebris.painted_material())
	return mesh
