class_name ChollaBurrProjectile
extends Node3D
## A burr in the air. Thrown by a Cholla-Burr it sticks to a player (ClingingBurrs). Shaken off or knocked
## back it belongs to the player, seeks the nearest enemy and hurts that one instead.

signal struck(target: Node3D)

const HIT_RADIUS := 0.75
const MODEL_SCALE := 1.35
const COLOR_TRAIL := Color("#EAD9A0")

var target: Node3D = null
var _data: ChollaBurrData
var _mesh: Mesh
var _thrower: Node3D = null
## Null while it is the enemy's; then the player who sent it.
var _credit: Node3D = null
var _direction := Vector3.FORWARD
var _speed := 8.5
var _elapsed := 0.0
var _lifetime := 1.1
var _model: MeshInstance3D = null


static func throw_at_player(cholla: ChollaBurrEnemy, direction: Vector3) -> ChollaBurrProjectile:
	if direction.length_squared() < 0.01:
		direction = cholla.movement.get_forward()
	var burr := _make(cholla.get_burr_mesh(), cholla.burr_data, cholla.get_parent(), cholla.global_position + Vector3(0.0, 1.0, 0.0) + direction * 0.5)
	burr._thrower = cholla
	burr._direction = direction
	burr._speed = cholla.burr_data.burr_speed
	burr._lifetime = cholla.burr_data.burr_lifetime
	return burr


## From a player onto `p_target`; without one it just drops a little way off.
static func fling(player: Node3D, mesh: Mesh, data: ChollaBurrData, p_target: Node3D, direction: Vector3) -> ChollaBurrProjectile:
	var burr := _make(mesh, data, player.get_parent(), player.global_position + Vector3(0.0, 1.0, 0.0))
	burr._become_players(player, p_target, direction)
	return burr


static func _make(mesh: Mesh, data: ChollaBurrData, host: Node, at: Vector3) -> ChollaBurrProjectile:
	var burr := ChollaBurrProjectile.new()
	burr._mesh = mesh
	burr._data = data
	burr._model = make_model(mesh)
	burr.add_child(burr._model)
	var trail := CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_TRAIL, 10, 0.2, 0.25, 0.22, 0.0)
	trail.local_coords = false
	burr.add_child(trail)
	host.add_child(burr)
	burr.add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	burr.global_position = at
	trail.emitting = true
	return burr


## The model's burr is skinned; without a skin its mesh sits at the rest pose.
static func make_model(mesh: Mesh) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.scale = Vector3.ONE * MODEL_SCALE
	model.position = -ChollaBurrEnemy.CUP_REST * MODEL_SCALE
	var pivot := MeshInstance3D.new()
	pivot.add_child(model)
	return pivot


func is_players() -> bool:
	return _credit != null


## The Tank's root slam sends it home.
func send_back(by: Node3D, push: Vector3) -> bool:
	if is_players():
		return false
	push.y = 0.0
	_become_players(by, _thrower if is_instance_valid(_thrower) else null, push.normalized() if push.length() > 0.05 else -_direction)
	return true


func _become_players(player: Node3D, p_target: Node3D, direction: Vector3) -> void:
	_credit = player
	target = p_target
	_direction = direction
	_speed = 14.0 if p_target != null else 6.0
	_lifetime = 1.0 if p_target != null else 0.35
	_elapsed = 0.0


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if target != null and (not is_instance_valid(target) or (target as EnemyBase).health.is_dead):
		target = null
		_lifetime = minf(_lifetime, _elapsed + 0.2)
	if target != null:
		var to_target := target.global_position - global_position
		to_target.y = 0.0
		_direction = to_target.normalized() if to_target.length() > 0.05 else _direction
	_model.rotate(_direction.cross(Vector3.UP).normalized(), -13.0 * delta)
	var step := _speed * delta
	# Shaken burrs hop over cover: they are the player's reward, not a second aiming test.
	if target == null:
		var query := PhysicsRayQueryParameters3D.create(global_position, global_position + _direction * (step + 0.2), 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			_finish()
			return
	global_position += _direction * step
	if is_players():
		if target != null and _flat_distance(target) <= HIT_RADIUS:
			_strike_enemy()
			return
	elif _strike_player():
		return
	if _elapsed >= _lifetime:
		_finish()


func _strike_player() -> bool:
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as PlayerTank
		if player == null or player.health.is_dead or _flat_distance(player) > HIT_RADIUS or absf(player.global_position.y - global_position.y + 1.0) > 1.4:
			continue
		if player.hurtbox.invulnerable or player.hurtbox.ignores_hits:
			continue # Dashing through one does not catch it.
		ClingingBurrs.stick(player, _mesh, _data, _thrower)
		struck.emit(player)
		_finish()
		return true
	return false


func _strike_enemy() -> void:
	var enemy := target as EnemyBase
	var hit := HitData.create(_data.shake_damage, HitData.HitStrength.MID, 5.0, _direction, _credit, 14.0)
	hit.hit_position = global_position
	enemy.hurtbox.receive_hit(hit)
	CentipedeFx.burst(get_parent(), global_position, CentipedeFx.SPARK, DesertEnemyVfx.COLOR_GOLD, 8, 7.0, 0.3, 0.2, 8.0)
	struck.emit(enemy)
	_finish()


func _finish() -> void:
	set_physics_process(false)
	CentipedeFx.burst(get_parent(), global_position, CentipedeFx.SHARD, COLOR_TRAIL, 7, 4.0, 0.4, 0.12, 12.0)
	queue_free()


func _flat_distance(node: Node3D) -> float:
	return Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
