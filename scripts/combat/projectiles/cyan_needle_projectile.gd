class_name CyanNeedleProjectile
extends Node3D
## High-speed electric-cyan (#00E5FF) needle bolt fired in a 3-shot volley by 12 — The Glasswing Skimmer.
## In another colour it is also the petal of 22 — The Night-Cereus.

const COLOR_CYAN_NEEDLE := Color(0.0, 0.898039, 1.0, 1.0) # #00E5FF
const TRAIL_LENGTH := 2.1

static var _needle_mesh: ArrayMesh = null
static var _trail_mesh: ArrayMesh = null

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 17.0
var _lifetime: float = 1.6
var _elapsed: float = 0.0
var _owner_entity: Node = null
var _hit_data: HitData = null
var _active: bool = false
var _hitbox: Hitbox3D = null
var _wall_detector: Area3D = null
## Tints the whole bolt; the white-hot core shows through as vertex colour.
var _material: StandardMaterial3D = null
var _trail: MeshInstance3D = null
var _travelled: float = 0.0


static func spawn_needle(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	speed: float,
	lifetime: float,
	hit_data: HitData,
	owner_entity: Node,
	color: Color = COLOR_CYAN_NEEDLE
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
	bolt._material.albedo_color = color
	bolt._activate()
	return bolt


func _ready() -> void:
	add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	_build_look()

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
	_hitbox.hit_landed.connect(func(_hb: Hurtbox3D, _hd: HitData) -> void: _finish(true))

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
	_wall_detector.body_entered.connect(func(_b: Node3D) -> void: _finish(true))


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
	_travelled += _speed * delta
	_trail.scale.z = clampf(_travelled / TRAIL_LENGTH, 0.05, 1.0)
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
	_travelled = 0.0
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


## `struck` is false when the needle merely runs out of range.
func _finish(struck: bool = false) -> void:
	if not _active:
		return
	_active = false
	if struck:
		_spawn_impact()
	if _hitbox != null:
		_hitbox.deactivate()
	queue_free()


func _spawn_impact() -> void:
	var host := get_parent_node_3d()
	if host == null or not host.is_inside_tree():
		return
	var color := _material.albedo_color
	var at := SteelFx.toward_camera(host, global_position, 1.0)
	SteelFx.glint(host, at, color, 1.9, 0.18, 45.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, color, 9, 7.0, 0.24, 0.18, 6.0, Vector3.UP * 0.5 - _direction, 60.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, color, 4, 4.0, 0.4, 0.13, 11.0, Vector3.UP * 0.7 - _direction, 50.0)


func _build_look() -> void:
	_material = SteelFx.glow_material(COLOR_CYAN_NEEDLE)
	var core := SteelFx.glow_material()
	if _needle_mesh == null:
		_needle_mesh = _flat_mesh(0.62, 0.62, 1.0)
		_trail_mesh = _flat_mesh(0.0, TRAIL_LENGTH, 0.0)
	_add_blade(_needle_mesh, _material, 0.34)
	_add_blade(_needle_mesh, core, 0.13)
	_trail = _add_blade(_trail_mesh, _material, 0.30)
	_trail.scale.z = 0.05


func _add_blade(mesh: Mesh, material: Material, width: float) -> MeshInstance3D:
	var blade := MeshInstance3D.new()
	blade.mesh = mesh
	blade.material_override = material
	blade.scale.x = width
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blade)
	return blade


## Flat pointed blade, one metre wide, from `ahead` in front to `behind` at the back, where it fades to `end_alpha`.
static func _flat_mesh(ahead: float, behind: float, end_alpha: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-0.5, 0.5]:
		for tip: float in [-ahead, behind]:
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(side, 0.0, 0.0))
			st.add_vertex(Vector3.ZERO)
			st.set_color(Color(1.0, 1.0, 1.0, end_alpha))
			st.add_vertex(Vector3(0.0, 0.0, tip))
	return st.commit()
