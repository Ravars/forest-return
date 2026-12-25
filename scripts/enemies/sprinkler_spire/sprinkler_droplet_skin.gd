class_name SprinklerDropletSkin
extends Node
## Look of one Sprinkler-Spire droplet: an inked teardrop with trailing beads and a spot on the floor below it,
## all in a single shared mesh. Splashes when the droplet is spent. Only the look: the projectile keeps its own rules.

const COLOR_LIME := Color("#AEE81E")
const COLOR_DEEP := Color("#5E8A12")
const COLOR_SHINE := Color("#F6FFC8")
const COLOR_INK := Color("#141210")
const COLOR_SPOT := Color("#2A3312")
const SEGMENTS := 10
## Distance along the flight (negative is the nose) and radius.
const PROFILE: Array[Vector2] = [
	Vector2(-0.24, 0.0), Vector2(-0.21, 0.10), Vector2(-0.10, 0.185), Vector2(0.04, 0.19),
	Vector2(0.18, 0.125), Vector2(0.36, 0.055), Vector2(0.56, 0.0),
]
const BEADS: Array[Vector2] = [Vector2(0.68, 0.062), Vector2(0.88, 0.038)]

static var _mesh: ArrayMesh = null

var _projectile: ToxicDropletProjectile
var _visual: MeshInstance3D
var _clock: float = 0.0


static func attach(projectile: ToxicDropletProjectile, flight_height: float) -> void:
	for child in projectile.get_children():
		var visual := child as MeshInstance3D
		if visual == null:
			continue
		if _mesh == null:
			_mesh = _build_mesh(flight_height)
		visual.mesh = _mesh
		visual.material_override = null
		var skin := SprinklerDropletSkin.new()
		skin._projectile = projectile
		skin._visual = visual
		skin._clock = randf() * TAU
		projectile.add_child(skin)
		skin._process(0.0)
		return


func _process(delta: float) -> void:
	_clock += delta
	var flight := _projectile.velocity
	if flight.length_squared() < 0.01:
		return
	var wobble := 0.12 * sin(_clock * 21.0)
	# The droplet can be batted back, so it always faces where it is going.
	_visual.basis = Basis.looking_at(flight).scaled_local(Vector3(1.0 - wobble, 1.0, 1.0 + wobble))


func _exit_tree() -> void:
	# Only a spent droplet splashes, not one that goes away together with its room.
	if _projectile == null or not _projectile.is_queued_for_deletion():
		return
	var host := _projectile.get_parent()
	if host != null and not host.is_queued_for_deletion():
		_splash.call_deferred(host.get_instance_id(), _projectile.global_position)


static func _splash(host_id: int, at: Vector3) -> void:
	var host := instance_from_id(host_id) as Node
	if host == null or not host.is_inside_tree():
		return
	CentipedeFx.burst(host, at, CentipedeFx.DROP, COLOR_LIME, 6, 3.6, 0.42, 0.24, 13.0)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, Color(COLOR_LIME, 0.55), 2, 0.8, 0.28, 0.6, 0.0)


static func _build_mesh(flight_height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_lathe(st, PROFILE, 0.0)
	_add_lathe(st, PROFILE, 0.035)
	for bead in BEADS:
		var r := bead.y
		var ball: Array[Vector2] = [Vector2(bead.x - r, 0.0), Vector2(bead.x - r * 0.5, r * 0.87), Vector2(bead.x + r * 0.5, r * 0.87), Vector2(bead.x + r, 0.0)]
		_add_lathe(st, ball, 0.0)
		_add_lathe(st, ball, 0.022)
	var floor_y := 0.045 - flight_height
	st.set_color(COLOR_SPOT)
	for i in range(SEGMENTS):
		st.add_vertex(Vector3(0.0, floor_y, 0.0))
		for k in [i, i + 1]:
			var a := TAU * float(k) / float(SEGMENTS)
			st.add_vertex(Vector3(cos(a) * 0.13, floor_y, sin(a) * 0.19))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color(1.12, 1.12, 1.12)
	st.set_material(mat)
	return st.commit()


## Spins `profile` round the flight axis. With `ink` above 0 it makes the outline: bigger, dark and inside out.
static func _add_lathe(st: SurfaceTool, profile: Array[Vector2], ink: float) -> void:
	for i in range(profile.size() - 1):
		for k in range(SEGMENTS):
			var quad: Array[Vector3] = []
			var colors: Array[Color] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var p := profile[i + corner.x]
				var a := TAU * float(k + corner.y) / float(SEGMENTS)
				var end := -1.0 if i + corner.x == 0 else (1.0 if i + corner.x == profile.size() - 1 else 0.0)
				var radius := p.y + (ink if end == 0.0 else 0.0)
				quad.append(Vector3(cos(a) * radius, sin(a) * radius, p.x + end * ink))
				var lit := sin(a) * 0.5 + 0.5
				var color := COLOR_DEEP.lerp(COLOR_LIME, clampf(lit * 1.7, 0.0, 1.0)).lerp(COLOR_SHINE, smoothstep(0.93, 1.0, lit) if p.x < 0.1 else 0.0)
				colors.append(COLOR_INK if ink > 0.0 else color)
			for index: int in ([0, 2, 1, 0, 3, 2] if ink > 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_color(colors[index])
				st.add_vertex(quad[index])
