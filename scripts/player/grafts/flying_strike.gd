class_name FlyingStrike
extends Hitbox3D
## A weapon that leaves the player's hand, or its echo. It strikes everyone on its way once, and once more on the
## way back if it returns. Walls stop it. Whoever launches it adds the looks and listens to `hit_landed`.

## Also fires when the room takes it away.
signal ended

const HEIGHT := 0.9
const CATCH_DISTANCE := 0.9
const LONGEST_RETURN := 1.2
## On the way back it pulls instead of throwing.
const RETURN_KNOCKBACK := 0.35

var turn_speed: float = 0.0

var _thrower: PlayerBase = null
var _hit: HitData = null
var _direction: Vector3 = Vector3.FORWARD
var _left: float = 0.0
var _speed: float = 20.0
var _comes_back: bool = false
var _returning: float = 0.0


static func launch(thrower: PlayerBase, hit: HitData, from: Vector3, direction: Vector3, reach: float, speed: float, radius: float, comes_back: bool = false) -> FlyingStrike:
	var strike := FlyingStrike.new()
	strike._thrower = thrower
	strike._hit = hit
	strike._direction = direction
	strike._speed = speed
	strike._comes_back = comes_back
	strike.owner_entity = thrower
	strike.collision_layer = thrower.maul_hitbox.collision_layer
	strike.collision_mask = thrower.maul_hitbox.collision_mask
	strike.monitorable = false
	var shape := CollisionShape3D.new()
	var ball := CylinderShape3D.new()
	ball.radius = radius
	ball.height = 1.6
	shape.shape = ball
	strike.add_child(shape)
	var start := Vector3(from.x, from.y + HEIGHT, from.z)
	var wall := thrower.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + direction * reach, 1))
	strike._left = reach if wall.is_empty() else start.distance_to(wall["position"])
	PlayerPowers.of(thrower).room_node().add_child(strike)
	strike.global_position = start
	strike.activate(hit)
	return strike


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_thrower) or not _thrower.is_inside_tree():
		queue_free()
		return
	rotate_y(turn_speed * delta)
	if _returning > 0.0:
		_fly_back(delta)
		return
	var step := minf(_speed * delta, _left)
	global_position += _direction * step
	_left -= step
	if _left > 0.0:
		return
	if not _comes_back:
		queue_free()
		return
	_returning = LONGEST_RETURN
	var pull := _hit.duplicate_for_delivery(-_direction, _thrower, global_position)
	pull.knockback_force *= RETURN_KNOCKBACK
	activate(pull)


func _fly_back(delta: float) -> void:
	_returning -= delta
	var home := _thrower.global_position + Vector3.UP * HEIGHT - global_position
	if _returning <= 0.0 or home.length() <= maxf(CATCH_DISTANCE, _speed * delta):
		queue_free()
		return
	global_position += home.normalized() * _speed * delta


func _exit_tree() -> void:
	ended.emit()
