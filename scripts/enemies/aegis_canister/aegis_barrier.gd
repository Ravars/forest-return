class_name AegisBarrier
extends Node3D
## Curved shield wall carried in front of the Aegis-Canister.
## Solid for the player, transparent for allies, and one-way: attacks coming from its front
## cannot reach enemies standing behind it unless they are heavy.

signal light_blocked(hit_data: HitData)
signal heavy_struck(hit_data: HitData)

const GROUP := &"attack_barriers"
const WALL_SHADER := preload("res://assets/vfx/enemies/shaders/fx_aegis_wall.gdshader")
const ENEMY_BODY_LAYER := 4
const ENEMY_HURTBOX_LAYER := 64
const CURVE_RADIUS := 2.6
const COLUMNS := 14
const ROWS := 8
const SOLID_SEGMENTS := 5
const SOLID_THICKNESS := 0.22
const RAISE_TIME := 0.32
const SHATTER_TIME := 0.45
const EXCEPTION_REFRESH := 0.4

var owner_enemy: EnemyBase = null
var is_up: bool = false

var _width: float = 3.5
var _height: float = 1.95
var _offset: float = 1.3
var _mesh: MeshInstance3D = null
var _material: ShaderMaterial = null
var _body: AnimatableBody3D = null
var _hurtbox: BarrierHurtbox = null
var _shapes: Array[CollisionShape3D] = []
var _hit_age: float = 9.0
var _exception_timer: float = 0.0
var _tween: Tween = null


## Hurtbox that hands every hit to the wall instead of to a health pool.
class BarrierHurtbox extends Hurtbox3D:
	var barrier: AegisBarrier = null

	func receive_hit(hit_data: HitData) -> bool:
		if hit_data == null or barrier == null or not barrier.is_up:
			return false
		return barrier.strike(hit_data)


func setup(enemy: EnemyBase, width: float, height: float, offset: float) -> void:
	owner_enemy = enemy
	_width = width
	_height = height
	_offset = offset
	add_to_group(GROUP)
	_build_mesh()
	_build_collision()
	_set_solid(false)


func _physics_process(delta: float) -> void:
	_hit_age += delta
	_material.set_shader_parameter(&"hit_age", _hit_age)
	if not is_up:
		return
	_exception_timer -= delta
	if _exception_timer <= 0.0:
		_exception_timer = EXCEPTION_REFRESH
		_let_allies_through()


func raise_wall() -> void:
	if is_up:
		return
	is_up = true
	_let_allies_through()
	_set_solid(true)
	_mesh.visible = true
	_material.set_shader_parameter(&"shatter", 0.0)
	_restart_tween()
	CentipedeFx.tween_param(_tween, _material, &"power", 0.0, 1.0, RAISE_TIME)


func shatter_wall() -> void:
	if not is_up:
		return
	is_up = false
	_set_solid(false)
	_restart_tween()
	CentipedeFx.tween_param(_tween, _material, &"shatter", 0.0, 1.0, SHATTER_TIME)
	_tween.tween_callback(_mesh.hide)


func set_charge(amount: float) -> void:
	_material.set_shader_parameter(&"charge", amount)


func set_damage_ratio(ratio: float) -> void:
	_material.set_shader_parameter(&"damage", clampf(ratio, 0.0, 1.0))


## Lunges the picture of the wall forwards for the shove; collision stays where it is.
func play_shove(distance: float) -> void:
	var tw := _mesh.create_tween()
	tw.tween_property(_mesh, ^"position:z", -distance, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_mesh, ^"position:z", 0.0, 0.32).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## Resolves a hit on the wall itself. Returns true only for heavy hits, which really connect.
func strike(hit_data: HitData) -> bool:
	if not is_in_front(_striker_position(hit_data)):
		return false
	flash_at(_striker_position(hit_data))
	if hit_data.is_heavy():
		heavy_struck.emit(hit_data)
		return true
	light_blocked.emit(hit_data)
	return false


func flash_at(world_position: Vector3) -> void:
	var local := to_local(world_position)
	_hit_age = 0.0
	_material.set_shader_parameter(&"hit_uv", Vector2(clampf(local.x, -_width * 0.5, _width * 0.5), clampf(1.0, 0.0, _height)))


func get_wall_point(world_position: Vector3) -> Vector3:
	var x := clampf(to_local(world_position).x, -_width * 0.5, _width * 0.5)
	return to_global(Vector3(x, 1.0, _depth_at(x)))


func is_in_front(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	return local.z < _depth_at(clampf(local.x, -_width * 0.5, _width * 0.5))


## True when an attack going `from` -> `to` has to cross the raised wall from its front side.
func covers(from: Vector3, to: Vector3) -> bool:
	if not is_up or not is_in_front(from) or is_in_front(to):
		return false
	var a := to_local(from)
	var b := to_local(to)
	var plane := -_offset
	var span := b.z - a.z
	var x := a.x if absf(span) < 0.001 else lerpf(a.x, b.x, clampf((plane - a.z) / span, 0.0, 1.0))
	return absf(x) <= _width * 0.5


## Barrier interceptor protocol called by CombatDelivery / Hitbox3D. True means this wall swallowed the hit.
func intercepts_hit(attacker: Node3D, hurtbox: Hurtbox3D, hit_data: HitData) -> bool:
	if hurtbox is BarrierHurtbox or hit_data.is_heavy():
		return false
	if owner_enemy == hurtbox.owner_entity:
		return false
	if covers(attacker.global_position, hurtbox.global_position):
		strike(hit_data)
		return true
	return false


## Called by Hitbox3D before a player's hit is delivered. True means the wall swallowed it.
static func intercepts(tree: SceneTree, attacker: Node3D, hurtbox: Hurtbox3D, hit_data: HitData) -> bool:
	return CombatDelivery.is_stopped_by_barrier(tree, attacker, hurtbox, hit_data)


func _striker_position(hit_data: HitData) -> Vector3:
	var striker := hit_data.source as Node3D
	return striker.global_position if is_instance_valid(striker) else global_position - hit_data.knockback_direction * 4.0


## The wall bows forwards in the middle and wraps back towards its ends.
func _depth_at(x: float) -> float:
	return -_offset + CURVE_RADIUS - sqrt(maxf(CURVE_RADIUS * CURVE_RADIUS - x * x, 0.0))


func _build_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(ROWS):
		for column in range(COLUMNS):
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x := lerpf(-_width * 0.5, _width * 0.5, (column + corner.x) / COLUMNS)
				var y := _height * (row + corner.y) / ROWS
				st.set_uv(Vector2(x, y))
				st.set_normal(Vector3(x, 0.0, _depth_at(x) + _offset - CURVE_RADIUS).normalized())
				st.add_vertex(Vector3(x, y, _depth_at(x)))
	_material = ShaderMaterial.new()
	_material.shader = WALL_SHADER
	_material.set_shader_parameter(&"size", Vector2(_width, _height))
	_mesh = MeshInstance3D.new()
	_mesh.name = "Wall"
	_mesh.mesh = st.commit()
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.visible = false
	add_child(_mesh)


func _build_collision() -> void:
	_body = AnimatableBody3D.new()
	_body.name = "SolidWall"
	_body.sync_to_physics = false
	_body.collision_layer = ENEMY_BODY_LAYER
	_body.collision_mask = 0
	add_child(_body)
	_hurtbox = BarrierHurtbox.new()
	_hurtbox.name = "WallHurtbox"
	_hurtbox.barrier = self
	_hurtbox.owner_entity = owner_enemy
	_hurtbox.collision_layer = ENEMY_HURTBOX_LAYER
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	add_child(_hurtbox)
	var segment := _width / SOLID_SEGMENTS
	for i in range(SOLID_SEGMENTS):
		var x := -_width * 0.5 + segment * (i + 0.5)
		var a := Vector3(x - segment * 0.5, 0.0, _depth_at(x - segment * 0.5))
		var b := Vector3(x + segment * 0.5, 0.0, _depth_at(x + segment * 0.5))
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b) + 0.04, _height, SOLID_THICKNESS)
		var along := (b - a).normalized()
		var frame := Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (a + b) * 0.5 + Vector3(0.0, _height * 0.5, 0.0))
		for host: CollisionObject3D in [_body, _hurtbox]:
			var shape := CollisionShape3D.new()
			shape.shape = box
			host.add_child(shape)
			shape.transform = frame
			_shapes.append(shape)


func _set_solid(enabled: bool) -> void:
	for shape in _shapes:
		shape.set_deferred(&"disabled", not enabled)


func _let_allies_through() -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is PhysicsBody3D:
			_body.add_collision_exception_with(node)
			(node as PhysicsBody3D).add_collision_exception_with(_body)


func _restart_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
