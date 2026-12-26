class_name WoodSplinterProjectile
extends Node3D
## Sharp flying wood-splinter projectile fired in a 7-shot fan by 08 — The Bark-Golem's Slam_Impact.

signal hit_target(position: Vector3, hit_player: bool)

const SPIN_SPEED := 16.0
const COLOR_AMBER_TIP := Color(1.0, 0.54902, 0.101961, 1.0)

static var _streak_mesh: ArrayMesh

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 12.5
var _lifetime: float = 1.4
var _elapsed: float = 0.0
var _owner_entity: Node = null
var _hit_data: HitData = null
var _active: bool = false

var _hitbox: Hitbox3D = null
var _wall_detector: Area3D = null
var _shard: MeshInstance3D = null


static func spawn_splinter(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	speed: float,
	lifetime: float,
	hit_data: HitData,
	owner_entity: Node
) -> WoodSplinterProjectile:
	var proj := WoodSplinterProjectile.new()
	proj.name = "WoodSplinterProjectile"
	proj._direction = Vector3(direction.x, 0.0, direction.z).normalized()
	if proj._direction.length_squared() < 0.0001:
		proj._direction = Vector3.FORWARD
	proj._speed = maxf(speed, 1.0)
	proj._lifetime = maxf(lifetime, 0.2)
	proj._hit_data = hit_data
	proj._owner_entity = owner_entity
	proj.position = origin
	parent.add_child(proj)
	proj.global_position = origin
	proj.rotation.y = atan2(-proj._direction.x, -proj._direction.z)
	proj._activate()
	return proj


func _ready() -> void:
	add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	_build_mesh()
	_build_collisions()


func _build_mesh() -> void:
	_shard = MeshInstance3D.new()
	_shard.mesh = BarkGolemDebris.splinter()
	_shard.scale = Vector3(1.5, 1.5, 1.15)
	_shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shard)

	# Flat amber streak: bright at the sliver, gone at its tail. Reads as speed from above.
	if _streak_mesh == null:
		_streak_mesh = _build_streak()
	var streak := MeshInstance3D.new()
	streak.mesh = _streak_mesh
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)


static func _build_streak() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tail := Color(COLOR_AMBER_TIP, 0.0)
	var tip := [Vector3(0.0, 0.0, -0.85), Color(1.0, 0.93, 0.72, 1.0)]
	var left := [Vector3(-0.17, 0.0, -0.15), Color(COLOR_AMBER_TIP, 0.85)]
	var right := [Vector3(0.17, 0.0, -0.15), Color(COLOR_AMBER_TIP, 0.85)]
	var end := [Vector3(0.0, 0.0, 1.5), tail]
	for corner: Array in [tip, left, right, left, end, right]:
		st.set_color(corner[1])
		st.add_vertex(corner[0])
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


func _build_collisions() -> void:
	_hitbox = Hitbox3D.new()
	_hitbox.name = "Hitbox3D"
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.monitoring = false
	_hitbox.monitorable = false
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.34
	col.shape = sphere
	_hitbox.add_child(col)
	add_child(_hitbox)
	_hitbox.hit_landed.connect(_on_hit_landed)

	_wall_detector = Area3D.new()
	_wall_detector.name = "WallDetector"
	_wall_detector.collision_layer = 0
	_wall_detector.collision_mask = 1
	_wall_detector.monitorable = false
	var wcol := CollisionShape3D.new()
	var wsphere := SphereShape3D.new()
	wsphere.radius = 0.24
	wcol.shape = wsphere
	_wall_detector.add_child(wcol)
	add_child(_wall_detector)
	_wall_detector.body_entered.connect(_on_wall_entered)


func _activate() -> void:
	_active = true
	if _hitbox != null:
		_hitbox.owner_entity = _owner_entity
		_hitbox.activate(_hit_data)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	global_position += _direction * _speed * delta
	_elapsed += delta
	_shard.rotate_object_local(Vector3.FORWARD, delta * SPIN_SPEED)

	# Proximity hit check against player Hurtbox3D at chest height
	if _check_player_proximity():
		return

	if _elapsed >= _lifetime:
		_finish(false)


func _check_player_proximity() -> bool:
	if get_tree() == null or _hit_data == null:
		return false
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node3D):
			continue
		var p := node as Node3D
		var hurtbox := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
		if hurtbox == null or hurtbox.invulnerable:
			continue
		var diff := hurtbox.global_position - global_position
		if Vector2(diff.x, diff.z).length() <= 0.65 and absf(diff.y) <= 1.0:
			var delivered := _hit_data.duplicate_for_delivery(_direction, _owner_entity, hurtbox.global_position)
			if hurtbox.receive_hit(delivered):
				_finish(true)
				return true
	return false


func reflect_from_slam(player: Node3D, origin: Vector3) -> bool:
	if _hitbox == null or _hitbox.owner_entity == player:
		return false
	var shooter := _hitbox.owner_entity as Node3D
	var dir := ProjectileReflector.compute_return_direction(self, shooter, origin)
	var hit := _hitbox._current_hit_data
	if hit != null:
		hit = hit.duplicate() as HitData
		hit.knockback_direction = dir
	_direction = dir
	_speed *= 1.3
	_owner_entity = player
	_hit_data = null
	_hitbox.owner_entity = player
	_hitbox.collision_mask = ProjectileReflector.ENEMY_HURTBOX_LAYER
	_hitbox.activate(hit)
	rotation.y = atan2(-dir.x, -dir.z)
	ProjectileReflector.lift_toward_shooter(self, shooter)
	_elapsed = minf(_elapsed, 0.0) - ProjectileReflector.REFLECTED_LIFETIME_BONUS
	return true


func _on_hit_landed(_hurtbox: Hurtbox3D, _hd: HitData) -> void:
	_finish(true)


func _on_wall_entered(_body: Node3D) -> void:
	_finish(false)


func _finish(hit_player: bool) -> void:
	if not _active:
		return
	_active = false
	if _hitbox != null:
		_hitbox.deactivate()
	hit_target.emit(global_position, hit_player)
	_shatter()
	queue_free()


## Snaps into slivers where it stops.
func _shatter() -> void:
	var host := get_parent()
	if host == null or not host.is_inside_tree():
		return
	BarkGolemDebris.throw(host, BarkGolemDebris.splinter(), global_position, global_position.y - 0.85, (Vector3.UP - _direction * 0.5).normalized(), 3, 3.6, 0.7, 0.26, 0.55)
	CentipedeFx.burst(host, global_position, CentipedeFx.SPARK, COLOR_AMBER_TIP, 5, 5.0, 0.2, 0.15, 6.0)
