class_name WoodSplinterProjectile
extends Node3D
## Sharp flying wood-splinter projectile fired in a 7-shot fan by 08 — The Bark-Golem's Slam_Impact.

signal hit_target(position: Vector3, hit_player: bool)

const COLOR_BARK_WOOD := Color(0.42, 0.27, 0.16, 1.0)
const COLOR_AMBER_TIP := Color(1.0, 0.54902, 0.101961, 1.0)

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 12.5
var _lifetime: float = 1.4
var _elapsed: float = 0.0
var _owner_entity: Node = null
var _hit_data: HitData = null
var _active: bool = false

var _hitbox: Hitbox3D = null
var _wall_detector: Area3D = null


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
	_build_mesh()
	_build_collisions()


func _build_mesh() -> void:
	var bark_mat := StandardMaterial3D.new()
	bark_mat.albedo_color = COLOR_BARK_WOOD
	bark_mat.roughness = 0.85

	var shaft := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.09, 0.72)
	box.material = bark_mat
	shaft.mesh = box
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)

	var tip_mat := StandardMaterial3D.new()
	tip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tip_mat.albedo_color = COLOR_AMBER_TIP

	var tip := MeshInstance3D.new()
	var tip_box := BoxMesh.new()
	tip_box.size = Vector3(0.08, 0.07, 0.22)
	tip_box.material = tip_mat
	tip.mesh = tip_box
	tip.position = Vector3(0.0, 0.0, -0.4)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tip)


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
	queue_free()
