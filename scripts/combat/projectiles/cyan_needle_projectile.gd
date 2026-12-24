class_name CyanNeedleProjectile
extends Node3D
## High-speed electric-cyan (#00E5FF) needle bolt fired in a 3-shot volley by 12 — The Glasswing Skimmer.

const COLOR_CYAN_NEEDLE := Color(0.0, 0.898039, 1.0, 1.0) # #00E5FF

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 17.0
var _lifetime: float = 1.6
var _elapsed: float = 0.0
var _owner_entity: Node = null
var _hit_data: HitData = null
var _active: bool = false
var _hitbox: Hitbox3D = null
var _wall_detector: Area3D = null
var _material: StandardMaterial3D = null


static func spawn_needle(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	speed: float,
	lifetime: float,
	hit_data: HitData,
	owner_entity: Node
) -> CyanNeedleProjectile:
	var bolt := CyanNeedleProjectile.new()
	bolt.name = "CyanNeedleProjectile"
	bolt._direction = Vector3(direction.x, 0.0, direction.z).normalized()
	if bolt._direction.length_squared() < 0.0001:
		bolt._direction = Vector3.FORWARD
	bolt._speed = maxf(speed, 2.0)
	bolt._lifetime = maxf(lifetime, 0.2)
	bolt._hit_data = hit_data
	bolt._owner_entity = owner_entity
	bolt.position = origin
	parent.add_child(bolt)
	bolt.global_position = origin
	bolt.rotation.y = atan2(-bolt._direction.x, -bolt._direction.z)
	bolt._activate()
	return bolt


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	_material = mat
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR_CYAN_NEEDLE
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 0.85)
	box.material = mat
	mesh_inst.mesh = box
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_inst)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.monitoring = false
	_hitbox.monitorable = false
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.34
	col.shape = sph
	_hitbox.add_child(col)
	add_child(_hitbox)
	_hitbox.hit_landed.connect(func(_hb: Hurtbox3D, _hd: HitData) -> void: _finish())

	_wall_detector = Area3D.new()
	_wall_detector.collision_layer = 0
	_wall_detector.collision_mask = 1
	_wall_detector.monitorable = false
	var wcol := CollisionShape3D.new()
	var wsph := SphereShape3D.new()
	wsph.radius = 0.22
	wcol.shape = wsph
	_wall_detector.add_child(wcol)
	add_child(_wall_detector)
	_wall_detector.body_entered.connect(func(_b: Node3D) -> void: _finish())


func _activate() -> void:
	_active = true
	if _hitbox != null:
		_hitbox.owner_entity = _owner_entity
		_hitbox.activate(_hit_data)


func _physics_process(delta: float) -> void:
	if not _active:
		return
	if not _bounce_off_mirror(_speed * delta):
		global_position += _direction * _speed * delta
	_elapsed += delta
	if _check_player_proximity():
		return
	if _elapsed >= _lifetime:
		_finish()


## A Mirror-Lily's glass sends it on. Glass the player has turned also makes the needle the player's.
func _bounce_off_mirror(step: float) -> bool:
	var lily := MirrorPath.find_mirror(get_tree(), global_position, _direction, step)
	if lily == null:
		return false
	global_position += _direction * lily.get_crossing(global_position, _direction)
	_direction = lily.reflect(_direction)
	rotation.y = atan2(-_direction.x, -_direction.z)
	_elapsed = 0.0
	if lily.is_turned and _hit_data != null:
		var hit := _hit_data.duplicate() as HitData
		hit.damage *= lily.lily_data.turned_damage_multiplier
		hit.knockback_direction = _direction
		_hit_data = null
		_owner_entity = get_tree().get_first_node_in_group(&"player")
		_hitbox.owner_entity = _owner_entity
		_hitbox.collision_mask = ProjectileReflector.ENEMY_HURTBOX_LAYER
		_hitbox.activate(hit)
		# It leaves from inside the lily's own hurtbox.
		_hitbox._already_hit.append(lily.hurtbox)
		_material.albedo_color = MirrorLilyVfx.COLOR_GOLD
	lily.register_bounce(global_position, _direction)
	return true


func _check_player_proximity() -> bool:
	if get_tree() == null or _hit_data == null:
		return false
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node3D):
			continue
		var p := node as Node3D
		var hb := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
		if hb == null or hb.invulnerable:
			continue
		var diff := hb.global_position - global_position
		if Vector2(diff.x, diff.z).length() <= 0.65 and absf(diff.y) <= 1.1:
			var delivered := _hit_data.duplicate_for_delivery(_direction, _owner_entity, hb.global_position)
			if hb.receive_hit(delivered):
				_finish()
				return true
	return false


func _finish() -> void:
	if not _active:
		return
	_active = false
	if _hitbox != null:
		_hitbox.deactivate()
	queue_free()
