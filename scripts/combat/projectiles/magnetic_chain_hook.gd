class_name MagneticChainHook
extends Area3D
## Electromagnet harpoon claw fired on a glowing orange chain by N3 The Magnet-Wench.
## Latches onto PlayerTank (if not invulnerable) to reel them inward, or embeds in floor on miss.

signal hook_latched(target_body: Node3D)
signal hook_missed(end_position: Vector3)

const COLOR_MAGNET_ORANGE := Color(1.0, 0.478431, 0.133333, 1.0) # #FF7A22
const COLOR_CHAIN_IRON := Color(0.28, 0.25, 0.23, 1.0)

static var _claw_mesh: BoxMesh = null
static var _claw_mat: StandardMaterial3D = null
static var _chain_mesh: BoxMesh = null
static var _chain_mat: StandardMaterial3D = null

var origin_pos: Vector3 = Vector3.ZERO
var travel_dir: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var max_range: float = 15.0
var damage: float = 12.0
var source_enemy: Node3D = null

var _traveled: float = 0.0
var _resolved: bool = false
var _chain_bar: MeshInstance3D = null


static func launch_hook(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	p_speed: float,
	p_max_range: float,
	p_damage: float,
	source: Node3D
) -> MagneticChainHook:
	var hook := MagneticChainHook.new()
	hook.name = "MagneticChainHook"
	hook.origin_pos = origin
	var flat_dir := Vector3(direction.x, 0.0, direction.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	hook.travel_dir = flat_dir
	hook.speed = p_speed
	hook.max_range = p_max_range
	hook.damage = p_damage
	hook.source_enemy = source
	hook.position = origin
	parent.add_child(hook)
	hook.global_position = origin
	return hook


func _ready() -> void:
	collision_layer = 32 # EnemyHitbox
	collision_mask = 17 # World (1) + PlayerHurtbox (16)
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.42
	col.shape = sphere
	add_child(col)

	if _claw_mesh == null:
		_claw_mesh = BoxMesh.new()
		_claw_mesh.size = Vector3(0.42, 0.32, 0.62)
	if _claw_mat == null:
		_claw_mat = StandardMaterial3D.new()
		_claw_mat.albedo_color = COLOR_MAGNET_ORANGE
		_claw_mat.emission_enabled = true
		_claw_mat.emission = COLOR_MAGNET_ORANGE
		_claw_mat.emission_energy_multiplier = 2.4
		_claw_mat.roughness = 0.35

	if _chain_mesh == null:
		_chain_mesh = BoxMesh.new()
		_chain_mesh.size = Vector3(0.11, 0.11, 1.0)
	if _chain_mat == null:
		_chain_mat = StandardMaterial3D.new()
		_chain_mat.albedo_color = COLOR_CHAIN_IRON
		_chain_mat.emission_enabled = true
		_chain_mat.emission = COLOR_MAGNET_ORANGE
		_chain_mat.emission_energy_multiplier = 0.75

	var claw := MeshInstance3D.new()
	claw.mesh = _claw_mesh
	claw.material_override = _claw_mat
	claw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(claw)

	_chain_bar = MeshInstance3D.new()
	_chain_bar.mesh = _chain_mesh
	_chain_bar.material_override = _chain_mat
	_chain_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chain_bar)

	rotation.y = atan2(travel_dir.x, travel_dir.z)
	_update_chain_visual()

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _resolved:
		return
	var step := speed * delta
	global_position += travel_dir * step
	_traveled += step
	_update_chain_visual()

	if _traveled >= max_range:
		_resolved = true
		monitoring = false
		hook_missed.emit(global_position)


func update_anchored_to(target_pos: Vector3) -> void:
	global_position = target_pos
	_update_chain_visual()


func _update_chain_visual() -> void:
	if _chain_bar == null:
		return
	var delta_vec := origin_pos - global_position
	var dist := delta_vec.length()
	if dist < 0.05:
		_chain_bar.visible = false
		return
	_chain_bar.visible = true
	var mid := (origin_pos + global_position) * 0.5
	_chain_bar.global_position = mid
	_chain_bar.scale = Vector3(1.0, 1.0, dist)
	var look_dir := delta_vec.normalized()
	_chain_bar.global_rotation = Vector3(0.0, atan2(look_dir.x, look_dir.z), 0.0)


func _on_area_entered(area: Area3D) -> void:
	if _resolved:
		return
	if area is Hurtbox3D:
		var hb := area as Hurtbox3D
		if hb.owner_entity == null or hb.owner_entity == source_enemy or not (hb.owner_entity is Node3D):
			return
		var target_3d := hb.owner_entity as Node3D
		var pull_dir := (origin_pos - target_3d.global_position)
		pull_dir.y = 0.0
		pull_dir = pull_dir.normalized() if pull_dir.length_squared() > 0.001 else -travel_dir
		var hit := HitData.create(
			damage,
			HitData.HitStrength.LIGHT,
			2.0,
			pull_dir,
			source_enemy
		)
		if hb.receive_hit(hit):
			_resolved = true
			set_deferred(&"monitoring", false)
			hook_latched.emit(target_3d)


func _on_body_entered(body: Node3D) -> void:
	if _resolved or body == source_enemy:
		return
	if body is StaticBody3D or body is CSGShape3D:
		_resolved = true
		set_deferred(&"monitoring", false)
		hook_missed.emit(global_position)
