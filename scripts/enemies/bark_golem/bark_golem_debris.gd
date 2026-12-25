class_name BarkGolemDebris
extends MultiMeshInstance3D
## Tumbling chunks thrown by the Bark-Golem: planks, splinters and bolts that fly, bounce once and shrink away.
## One draw call per throw, no physics bodies. Frees itself.

const GRAVITY := 17.0

static var _material: StandardMaterial3D
static var _plank: ArrayMesh
static var _splinter: ArrayMesh
static var _bolt: CylinderMesh

var _places := PackedVector3Array()
var _velocities := PackedVector3Array()
var _axes := PackedVector3Array()
var _spins := PackedFloat32Array()
var _angles := PackedFloat32Array()
var _sizes := PackedFloat32Array()
var _floor_y: float = 0.0
var _life: float = 1.0
var _elapsed: float = 0.0


## Throws `count` pieces from `at` around `direction`. `scatter` 0 is a straight jet, 1 goes everywhere.
static func throw(host: Node, piece: Mesh, at: Vector3, floor_y: float, direction: Vector3, count: int, speed: float, scatter: float, size: float, life: float) -> BarkGolemDebris:
	var debris := BarkGolemDebris.new()
	debris._floor_y = floor_y + 0.05
	debris._life = life
	for i in range(count):
		var stray := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.0), randf_range(-1.0, 1.0)) * scatter
		var out := (direction + stray).normalized()
		debris._places.append(at + stray * 0.35)
		debris._velocities.append(out * speed * randf_range(0.55, 1.1))
		debris._axes.append(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0) + 0.01).normalized())
		debris._spins.append(randf_range(7.0, 17.0))
		debris._angles.append(randf_range(0.0, TAU))
		debris._sizes.append(size * randf_range(0.6, 1.15))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = piece
	many.instance_count = count
	debris.multimesh = many
	debris.top_level = true
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	debris.custom_aabb = AABB(at - Vector3.ONE * 8.0, Vector3.ONE * 16.0)
	host.add_child(debris)
	debris.global_transform = Transform3D.IDENTITY
	debris._place_all()
	return debris


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _life:
		queue_free()
		return
	for i in range(_places.size()):
		var velocity := _velocities[i]
		velocity.y -= GRAVITY * delta
		var at := _places[i] + velocity * delta
		if at.y < _floor_y:
			at.y = _floor_y
			velocity = Vector3(velocity.x * 0.45, -velocity.y * 0.32 if velocity.y < -2.0 else 0.0, velocity.z * 0.45)
			_spins[i] *= 0.35
		_places[i] = at
		_velocities[i] = velocity
		_angles[i] += _spins[i] * delta
	_place_all()


func _place_all() -> void:
	var fade := clampf((_life - _elapsed) / (_life * 0.3), 0.0, 1.0)
	for i in range(_places.size()):
		multimesh.set_instance_transform(i, Transform3D(Basis(_axes[i], _angles[i]).scaled(Vector3.ONE * maxf(_sizes[i] * fade, 0.001)), _places[i]))


## Shaded material whose colour is painted on the mesh.
static func painted_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material


## Broken shield board: bark on one side, pale fresh wood on the others, jagged ends. About 1 m long.
static func plank() -> ArrayMesh:
	if _plank == null:
		_plank = _board(0.13, 0.055, PackedFloat32Array([0.50, 0.34, 0.46]), PackedFloat32Array([-0.40, -0.52, -0.36]))
	return _plank


## Long wood sliver, pointed at -Z.
static func splinter() -> ArrayMesh:
	if _splinter == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring: Array[Vector3] = [Vector3(0.10, 0.0, 0.12), Vector3(0.0, 0.07, 0.16), Vector3(-0.09, 0.01, 0.08), Vector3(0.01, -0.06, 0.12)]
		var tails: Array[Vector3] = [Vector3(0.07, 0.01, 0.50), Vector3(0.01, 0.04, 0.38), Vector3(-0.06, 0.0, 0.56), Vector3(0.0, -0.03, 0.42)]
		var tones: Array[Color] = [Color("#C99A5F"), Color("#6A462B"), Color("#A87846"), Color("#4A2F1C")]
		for i in range(4):
			var next := (i + 1) % 4
			_triangle(st, ring[i], ring[next], Vector3(0.0, 0.0, -0.52), tones[i])
			_triangle(st, ring[next], ring[i], tails[i], tones[(i + 1) % 4])
		st.generate_normals()
		_splinter = st.commit()
		_splinter.surface_set_material(0, painted_material())
	return _splinter


static func bolt() -> CylinderMesh:
	if _bolt == null:
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color("#6F7770")
		steel.roughness = 0.45
		_bolt = CylinderMesh.new()
		_bolt.top_radius = 0.5
		_bolt.bottom_radius = 0.5
		_bolt.height = 0.55
		_bolt.radial_segments = 6
		_bolt.rings = 0
		_bolt.material = steel
	return _bolt


static func _board(half_width: float, half_depth: float, tops: PackedFloat32Array, bottoms: PackedFloat32Array) -> ArrayMesh:
	var bark := Color("#6A462B")
	var fresh := Color("#CDAE80")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(2):
		var x0 := lerpf(-half_width, half_width, i * 0.5)
		var x1 := lerpf(-half_width, half_width, (i + 1) * 0.5)
		for side: float in [-1.0, 1.0]:
			var z := half_depth * side
			var tone := bark.lightened(0.12 * i) if side < 0.0 else fresh.darkened(0.12 * i)
			_quad(st, Vector3(x0, bottoms[i], z), Vector3(x1, bottoms[i + 1], z), Vector3(x1, tops[i + 1], z), Vector3(x0, tops[i], z), tone)
		_quad(st, Vector3(x0, tops[i], -half_depth), Vector3(x1, tops[i + 1], -half_depth), Vector3(x1, tops[i + 1], half_depth), Vector3(x0, tops[i], half_depth), fresh)
		_quad(st, Vector3(x0, bottoms[i], -half_depth), Vector3(x1, bottoms[i + 1], -half_depth), Vector3(x1, bottoms[i + 1], half_depth), Vector3(x0, bottoms[i], half_depth), fresh)
	for i: int in [0, 2]:
		var x := -half_width if i == 0 else half_width
		_quad(st, Vector3(x, bottoms[i], -half_depth), Vector3(x, bottoms[i], half_depth), Vector3(x, tops[i], half_depth), Vector3(x, tops[i], -half_depth), fresh.darkened(0.3))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, painted_material())
	return mesh


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Color) -> void:
	_triangle(st, a, b, c, tone)
	_triangle(st, a, c, d, tone)


static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
	for corner: Vector3 in [a, b, c]:
		st.set_color(tone)
		st.set_smooth_group(-1)
		st.add_vertex(corner)
