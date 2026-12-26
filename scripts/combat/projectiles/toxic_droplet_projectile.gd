class_name ToxicDropletProjectile
extends Area3D
## Low-speed toxic-lime droplet fired in 3 rotating spiral streams by N1 The Sprinkler-Spire.
## Reuses a cached StandardMaterial3D + SphereMesh to avoid runtime GPU shader compilation stalls.

const COLOR_LIME_SPRAY := Color(0.682353, 0.909804, 0.117647, 1.0) # #AEE81E

static var _shared_mesh: SphereMesh = null
static var _shared_mat: StandardMaterial3D = null

var velocity: Vector3 = Vector3.ZERO
var damage: float = 10.0
var lifetime: float = 3.4
var source_enemy: Node3D = null

var _elapsed: float = 0.0
var _consumed: bool = false


static func spawn_droplet(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	speed: float,
	dmg: float,
	max_life: float,
	source: Node3D
) -> ToxicDropletProjectile:
	var proj := ToxicDropletProjectile.new()
	proj.name = "ToxicDroplet"
	var flat_dir := Vector3(direction.x, 0.0, direction.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	proj.velocity = flat_dir * speed
	proj.damage = dmg
	proj.lifetime = max_life
	proj.source_enemy = source
	proj.position = origin
	parent.add_child(proj)
	proj.global_position = origin
	return proj


func _ready() -> void:
	add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	collision_layer = 32 # EnemyHitbox
	collision_mask = 17 # World (1) + PlayerHurtbox (16)
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.24
	col.shape = sphere
	add_child(col)

	if _shared_mesh == null:
		_shared_mesh = SphereMesh.new()
		_shared_mesh.radius = 0.20
		_shared_mesh.height = 0.40
		_shared_mesh.radial_segments = 10
		_shared_mesh.rings = 6
	if _shared_mat == null:
		_shared_mat = StandardMaterial3D.new()
		_shared_mat.albedo_color = COLOR_LIME_SPRAY
		_shared_mat.emission_enabled = true
		_shared_mat.emission = COLOR_LIME_SPRAY
		_shared_mat.emission_energy_multiplier = 2.2
		_shared_mat.roughness = 0.25

	var mi := MeshInstance3D.new()
	mi.mesh = _shared_mesh
	mi.material_override = _shared_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	global_position += velocity * delta
	_elapsed += delta
	if _elapsed >= lifetime:
		_consume()


func reflect_from_slam(player: Node3D, origin: Vector3) -> bool:
	if source_enemy == player:
		return false
	var shooter := source_enemy
	var dir := ProjectileReflector.compute_return_direction(self, shooter, origin)
	velocity = dir * maxf(velocity.length(), 6.0) * 1.3
	source_enemy = player
	collision_mask = 1 | ProjectileReflector.ENEMY_HURTBOX_LAYER
	ProjectileReflector.lift_toward_shooter(self, shooter)
	_elapsed = minf(_elapsed, 0.0) - ProjectileReflector.REFLECTED_LIFETIME_BONUS
	return true


func _on_area_entered(area: Area3D) -> void:
	if _consumed:
		return
	if area is Hurtbox3D:
		var hb := area as Hurtbox3D
		if hb.owner_entity != null and hb.owner_entity == source_enemy:
			return
		var hit := HitData.create(
			damage,
			HitData.HitStrength.LIGHT,
			2.5,
			velocity.normalized(),
			source_enemy
		)
		if hb.receive_hit(hit):
			_consume()


func _on_body_entered(body: Node3D) -> void:
	if _consumed or body == source_enemy:
		return
	if body is StaticBody3D or body is CSGShape3D:
		_consume()


func _consume() -> void:
	if _consumed:
		return
	_consumed = true
	queue_free()
