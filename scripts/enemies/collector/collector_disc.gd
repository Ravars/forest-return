class_name CollectorDisc
extends Node3D
## The Collector's saw blade, thrown flat over the floor. Flies out, hangs for a moment and comes back to wherever the
## Collector is by then. Each leg can hit a player once, and each is shown on the floor first.

signal caught

const RADIUS := 1.05
const SPEED := 17.0
const REACH := 9.5
const HOVER := 0.55
const DAMAGE := 14.0
const HEIGHT := 0.75

var _collector: CollectorEnemy = null
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _legs: int = 2
var _flown: float = 0.0
var _hover: float = 0.0
var _has_hit: bool = false
var _blade: Node3D = null


## `legs`: 2 is out and back; with 3 it goes for the player once more in between.
static func throw_from(collector: CollectorEnemy, direction: Vector3, legs: int) -> CollectorDisc:
	var disc := CollectorDisc.new()
	disc._collector = collector
	disc._legs = legs
	disc._from = collector.global_position + Vector3.UP * HEIGHT
	disc._to = disc._stop_at_wall(disc._from, direction, REACH)
	collector.get_parent().add_child(disc)
	disc.global_position = disc._from
	return disc


func _ready() -> void:
	_blade = Node3D.new()
	add_child(_blade)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _collector.rig.part(&"Saw").mesh
	mesh.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO) * _collector.rig.from_rest(&"Saw")
	_blade.add_child(mesh)
	var sparks := SharedFx.make_particles(SharedFx.SPARK, CollectorEnemy.COLOR_SPARK, 16, 5.0, 0.3, 0.24, 6.0)
	sparks.local_coords = false
	add_child(sparks)
	sparks.one_shot = false
	sparks.emitting = true


func _process(delta: float) -> void:
	_blade.rotate_y(-30.0 * delta)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_collector) or _collector.health.is_dead:
		vanish()
		return
	if _hover > 0.0:
		_hover -= delta
		if _hover <= 0.0:
			_has_hit = false
			_flown = 0.0
		return
	if _legs == 1:
		_to = _collector.global_position + Vector3.UP * HEIGHT # It walks; the blade still finds it.
	var left := _to - global_position
	_flown += SPEED * delta
	if left.length() <= SPEED * delta or _flown > REACH * 2.5:
		global_position = _to
		_land()
		return
	global_position += left.normalized() * SPEED * delta
	if not _has_hit:
		_has_hit = _collector.strike_circle(global_position - Vector3.UP * HEIGHT, RADIUS, DAMAGE, HitData.HitStrength.MID, 6.0) > 0


func _land() -> void:
	_legs -= 1
	if _legs <= 0:
		caught.emit()
		queue_free()
		return
	_hover = HOVER
	_from = global_position
	var goal := _collector.global_position
	if _legs > 1 and _collector.sensor.has_valid_target():
		var way := _collector.sensor.target.global_position - _from
		way.y = 0.0
		_to = _stop_at_wall(_from, way.normalized(), way.length() + 2.5)
		goal = _to
	var ground := Vector3.UP * (HEIGHT - 0.07)
	goal.y = _from.y - ground.y
	if goal.distance_to(_from - ground) > 0.5:
		SharedFx.lane(get_parent(), PackedVector3Array([_from - ground, goal]), RADIUS * 2.0, HOVER, CollectorEnemy.COLOR_DANGER)


func _stop_at_wall(from: Vector3, direction: Vector3, length: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(from, from + direction * (length + 0.6), 1)
	var wall := _collector.get_world_3d().direct_space_state.intersect_ray(ray)
	return from + direction * (length if wall.is_empty() else maxf(from.distance_to(wall["position"]) - 0.6, 0.2))


## Gone without a hit: its thrower was beaten or staggered.
func vanish() -> void:
	SharedFx.burst(get_parent(), global_position, SharedFx.SPARK, CollectorEnemy.COLOR_SPARK, 12, 7.0, 0.35, 0.28, 9.0)
	queue_free()
