class_name WeaponVine
extends Node3D
## A living vine that hangs from a weapon: the whip of the Bramble Whip, and what ties the stump to its handle.
## Left alone its end falls and drags over the ground. lash() sends the end along a path, and the rest follows it.

const LINK_LENGTH := 0.30 # as modelled
const GRAVITY := 22.0
const DRAG := 3.5
## The end gets back to hanging this fast after a lash, in metres per second.
const COME_BACK := 26.0
## Where the end of a whip comes to lie, seen from the player.
const REST_AT := Vector3(1.9, 0.0, 1.1)

var end_piece: MeshInstance3D = null

## Above 0 the vine is a whip: along the path the part by the hand is this many seconds ahead of the end, so a bend runs
## down its length and the end comes last.
var lead: float = 0.0

var _player: PlayerBase = null
var _anchor: Node3D = null
var _offset: Vector3 = Vector3.ZERO
var _links: MultiMesh = null
var _slack: float = 1.0
var _floor_gap: float = 0.1
var _end: Vector3 = Vector3.ZERO
var _middle: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO
var _path: Callable
var _time: float = 0.0
var _path_length: float = 0.0
var _points: PackedVector3Array = []
var _since_lash: float = 1.0


static func hang(player: PlayerBase, anchor: Node3D, offset: Vector3, link: Mesh, tip: Mesh, links: int, slack: float, floor_gap: float) -> WeaponVine:
	var vine := WeaponVine.new()
	vine.name = "WeaponVine"
	vine.top_level = true
	vine._player = player
	vine._anchor = anchor
	vine._offset = offset
	vine._slack = slack
	vine._floor_gap = floor_gap
	vine._links = MultiMesh.new()
	vine._links.transform_format = MultiMesh.TRANSFORM_3D
	vine._links.mesh = link
	vine._links.instance_count = links
	var body := MultiMeshInstance3D.new()
	body.multimesh = vine._links
	# The links move every frame, far from where the node is.
	body.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	vine.add_child(body)
	vine.end_piece = MeshInstance3D.new()
	vine.end_piece.mesh = tip
	vine.add_child(vine.end_piece)
	return vine


## `path` takes the seconds since now and gives where the end is, seen from the player (x right, -z ahead).
func lash(path: Callable, seconds: float) -> void:
	_path = path
	_path_length = seconds
	_time = 0.0


func let_go() -> void:
	_path = Callable()


func is_lashing() -> bool:
	return _path.is_valid()


func end_position() -> Vector3:
	return _end


func _ready() -> void:
	# Drawn after the animation has moved the hand.
	process_priority = 10
	_end = _player.global_position + Vector3.UP * 0.3
	_middle = _end


func _process(delta: float) -> void:
	var from := hand_now(_anchor) * _offset
	global_position = _player.global_position
	if _path.is_valid():
		_time += delta
		var was := _end
		_end = _end.lerp(_player.global_transform * (_path.call(_time) as Vector3), 1.0 - exp(-45.0 * delta))
		_speed = ((_end - was) / maxf(delta, 0.001)).limit_length(COME_BACK)
		if _time >= _path_length:
			_path = Callable()
	else:
		_hang(from, delta)
	var sag := Vector3.DOWN * maxf(_slack - from.distance_to(_end), 0.0) * 0.35
	var middle := (from + _end) * 0.5 + sag
	# The middle trails behind the end, which bends the vine like a whip.
	_middle = _middle.lerp(middle, 1.0 - exp(-(22.0 if _path.is_valid() else 14.0) * delta))
	_middle.y = maxf(_middle.y, _player.global_position.y + 0.06)
	if lead > 0.0:
		_bend(from, delta)
	_draw(from)


## Where `held` is this very frame. What hangs on a bone follows the animation only after everything has been processed,
## and a fast swing would tear the vine off its handle.
static func hand_now(held: Node3D) -> Transform3D:
	var bone := held as BoneAttachment3D
	var local := Transform3D.IDENTITY
	if bone == null:
		bone = held.get_parent() as BoneAttachment3D
		local = held.transform
	var skeleton := bone.get_skeleton()
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone.bone_idx) * local


func _hang(from: Vector3, delta: float) -> void:
	if lead > 0.0 and Vector2(_end.x - from.x, _end.z - from.z).length() < 1.5:
		# A whip at rest lies in a bend over the ground, not in a heap.
		var beside := _player.global_transform * REST_AT - _end
		_speed += Vector3(beside.x, 0.0, beside.z) * 40.0 * delta
	_speed += Vector3.DOWN * GRAVITY * delta
	_speed *= exp(-DRAG * delta)
	_end += _speed * delta
	var lowest := _player.global_position.y + _floor_gap
	if _end.y < lowest:
		_end.y = lowest
		_speed = Vector3(_speed.x, 0.0, _speed.z) * exp(-9.0 * delta)
	var away := _end - from
	if away.length() > _slack:
		var pulled := from + away.normalized() * _slack
		_end = _end.move_toward(pulled, maxf(COME_BACK * delta, (away.length() - _slack) * 0.25))
		_end.y = maxf(_end.y, lowest)


## Where the points of a whip are now. They hurry along a lash, and calm down after it.
func _bend(from: Vector3, delta: float) -> void:
	var count := _links.instance_count
	var fresh := _points.is_empty()
	_since_lash = 0.0 if _path.is_valid() else _since_lash + delta
	var haste := 90.0 if _path.is_valid() else lerpf(16.0, 60.0, clampf(_since_lash / 0.35, 0.0, 1.0))
	var lowest := _player.global_position.y + 0.06
	for i in count:
		var part := float(i + 1) / count
		var to := _curve(from, part)
		if _path.is_valid():
			to = from.lerp(_player.global_transform * (_path.call(_time + lead * (1.0 - part)) as Vector3), part)
		if fresh:
			_points.append(to)
		_points[i] = _points[i].lerp(to, 1.0 - exp(-haste * (2.0 - part) * delta))
		_points[i].y = maxf(_points[i].y, lowest)
	_end = _points[count - 1]


func _draw(from: Vector3) -> void:
	var inverse := global_transform.affine_inverse()
	var count := _links.instance_count
	var at := from
	var along := Vector3.FORWARD
	for i in count:
		var next := _points[i] if lead > 0.0 else _curve(from, float(i + 1) / count)
		var step := next - at
		if step.length() > 0.001:
			along = step.normalized()
		_links.set_instance_transform(i, inverse * Transform3D(_facing(along, maxf(step.length(), 0.02) / LINK_LENGTH), at))
		at = next
	end_piece.global_transform = Transform3D(_facing(along, 1.0), _end)


func _curve(from: Vector3, t: float) -> Vector3:
	return from.lerp(_middle, t).lerp(_middle.lerp(_end, t), t)


## Links are modelled along +Z.
static func _facing(along: Vector3, stretch: float) -> Basis:
	var side := Vector3.UP.cross(along)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	return Basis(side, along.cross(side).normalized(), along * stretch)
