class_name PollenOrbitPod
extends Node3D
## Destructible glass seed-pod orbiting N2 The Pollen-Gyro.
## Heavy hits shatter the pod instantly; light hits chip its HP until shattered.
## Shattering 2 pods breaks ring symmetry and opens a permanent safe quadrant.

signal pod_shattered(pod_index: int)

const COLOR_AQUA_GLASS := Color(0.431373, 0.921569, 1.0, 0.72) # #6EEBFF
const COLOR_SOLAR_FLASH := Color(1.0, 0.831373, 0.278431, 0.95) # #FFD447

static var _pod_mesh: SphereMesh = null
static var _mat_idle: StandardMaterial3D = null
static var _mat_flash: StandardMaterial3D = null

var pod_index: int = 0
var max_hp: float = 18.0
var current_hp: float = 18.0
var is_broken: bool = false
var hurtbox: Hurtbox3D = null

var _mesh_inst: MeshInstance3D = null


func setup(p_index: int, p_hp: float) -> void:
	pod_index = p_index
	max_hp = maxf(p_hp, 1.0)
	current_hp = max_hp
	is_broken = false


func _ready() -> void:
	if _pod_mesh == null:
		_pod_mesh = SphereMesh.new()
		_pod_mesh.radius = 0.28
		_pod_mesh.height = 0.56
		_pod_mesh.radial_segments = 12
		_pod_mesh.rings = 8
	if _mat_idle == null:
		_mat_idle = StandardMaterial3D.new()
		_mat_idle.albedo_color = COLOR_AQUA_GLASS
		_mat_idle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_idle.emission_enabled = true
		_mat_idle.emission = COLOR_AQUA_GLASS
		_mat_idle.emission_energy_multiplier = 1.6
		_mat_idle.roughness = 0.15
	if _mat_flash == null:
		_mat_flash = StandardMaterial3D.new()
		_mat_flash.albedo_color = COLOR_SOLAR_FLASH
		_mat_flash.emission_enabled = true
		_mat_flash.emission = COLOR_SOLAR_FLASH
		_mat_flash.emission_energy_multiplier = 2.8
		_mat_flash.roughness = 0.15

	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.name = "PodGlassMesh"
	_mesh_inst.mesh = _pod_mesh
	_mesh_inst.material_override = _mat_idle
	_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh_inst)

	hurtbox = Hurtbox3D.new()
	hurtbox.name = "PodHurtbox3D"
	hurtbox.owner_entity = self
	hurtbox.collision_layer = 64 # EnemyHurtbox
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.36
	col.shape = sphere
	hurtbox.add_child(col)
	add_child(hurtbox)

	hurtbox.hit_received.connect(_on_hit_received)


func set_telegraph_flash(flashing: bool) -> void:
	if _mesh_inst == null or is_broken:
		return
	_mesh_inst.material_override = _mat_flash if flashing else _mat_idle


func shatter() -> void:
	if is_broken:
		return
	is_broken = true
	visible = false
	if hurtbox != null:
		hurtbox.set_active(false)
	pod_shattered.emit(pod_index)


func _on_hit_received(hit_data: HitData) -> void:
	if is_broken or hit_data == null:
		return
	if hit_data.is_heavy():
		shatter()
		return
	current_hp -= hit_data.damage
	if current_hp <= 0.0:
		shatter()
