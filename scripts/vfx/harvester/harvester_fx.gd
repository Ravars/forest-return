class_name HarvesterFx
extends RefCounted
## Fire, smoke and warning shapes for the Harvester fight. Particle plumbing comes from CentipedeFx.

const _SH := "res://assets/vfx/harvester/shaders/"
const SECTOR_SHADER := preload(_SH + "hv_sector.gdshader")
const LAVA_SHADER := preload(_SH + "hv_lava.gdshader")
const POOL_SHADER := preload(_SH + "hv_lava_pool.gdshader")

const DANGER := Color("#FF2A5F")
const FIRE := Color("#FF5E00")
const HOT := Color("#FFC24A")
const SOOT := Color(0.13, 0.115, 0.11, 0.82)
const SMOKE := Color(0.36, 0.33, 0.31, 0.70)
const DUST := Color(0.72, 0.60, 0.47, 0.85)

static var _glob_material: ShaderMaterial = null
static var _glob_mesh: SphereMesh = null


static func ground(point: Vector3, height: float = 0.06) -> Vector3:
	return Vector3(point.x, height, point.z)


## Danger wedge parented to `host` and opening along its -Z. `sweep_from` picks the side the
## strike starts on (-1 left, 1 right); 0 fills outwards.
static func sector(host: Node3D, xform: Transform3D, radius: float, half_angle_degrees: float, duration: float, sweep_from: float) -> MeshInstance3D:
	var mi := CentipedeFx.ground_quad(host, xform.origin, radius, SECTOR_SHADER)
	mi.global_transform = xform
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter(&"color", DANGER)
	mat.set_shader_parameter(&"half_angle", deg_to_rad(half_angle_degrees))
	mat.set_shader_parameter(&"sweep_from", sweep_from)
	CentipedeFx.animate(mi, &"progress", 0.0, 1.0, duration, false)
	return mi


## Fireball with embers and trailing soot. `power` 1.0 is a missile, 2.0 a boss-sized blast.
static func explosion(host: Node, at: Vector3, power: float) -> void:
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, SOOT, int(7 * power), 3.2 * power, 0.75, 0.95 * power, -1.6)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, FIRE, int(8 * power), 3.6 * power, 0.36, 0.85 * power, -1.0)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, HOT, int(5 * power), 2.0 * power, 0.24, 0.62 * power, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.GLOW, FIRE, 1, 0.01, 0.20, 3.4 * power, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, HOT, int(9 * power), 8.0 * power, 0.34, 0.34, 14.0)
	CentipedeFx.shockwave(host, ground(at), 1.7 * power, FIRE, 0.26)


static func glob_mesh() -> MeshInstance3D:
	if _glob_mesh == null:
		_glob_mesh = SphereMesh.new()
		_glob_mesh.radius = 0.30
		_glob_mesh.height = 0.60
		_glob_mesh.radial_segments = 14
		_glob_mesh.rings = 7
		_glob_material = ShaderMaterial.new()
		_glob_material.shader = LAVA_SHADER
		_glob_material.set_shader_parameter(&"heat", 0.72)
		_glob_material.set_shader_parameter(&"scale", 6.0)
		_glob_mesh.material = _glob_material
	var mi := MeshInstance3D.new()
	mi.mesh = _glob_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
