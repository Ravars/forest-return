class_name CleanupRobot
extends Node3D
## 04-CLN, the cleanup robot. It has no quarrel with anybody: to it, a fallen plant is organic debris for the wall chute.
## Tracks, wheels and brush are not part of its clips; they turn here by the distance each track really covers.

signal chute_fed

const MODEL_SCALE := 1.12
## One turn of the track pattern, the rolling radius of each wheel and half the gap between the tracks, in model metres.
const LINK := 0.0745
const WHEEL_RADII: Array[float] = [0.170, 0.115, 0.115, 0.115, 0.180, 0.135]
const HALF_GAUGE := 0.60
## Where the robot's Model stands, in the space of the Sprout model it picks up. The clips of both only fit like this.
const BESIDE_BODY := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(0.28244, 0.0, 0.87325))
## The chute opening from the robot, when it lets go: to its left, and ahead (metres).
const CHUTE_LEFT := 0.30 * MODEL_SCALE
const CHUTE_AHEAD := 1.95 * MODEL_SCALE
## In the Dump clip.
const LETS_GO := 1.60
const BODY_IS_GONE := 2.0
const LOOPS: Array[StringName] = [&"CLN_Idle", &"CLN_Drive", &"CLN_DragLoop"]
const SFX_TREADS := preload("res://assets/audio/bosses/harvester/harvester_tread_roll.wav")
const SFX_SERVO := preload("res://assets/audio/hub/hub_elevator_clank.wav")

@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $Model.find_children("*", "AnimationPlayer", true, false)[0]

var _skeleton: Skeleton3D = null
var _tracks: MeshInstance3D = null
var _roll_shapes: Array[int] = [-1, -1] # left, right
var _parts: Array[Dictionary] = []
var _rolled: Array[float] = [0.0, 0.0]
var _last: Transform3D
var _treads: AudioStreamPlayer3D = null
var _pace: float = 0.0


func _ready() -> void:
	# After the AnimationPlayer, which would otherwise put the wheels back.
	process_priority = 10
	for clip in LOOPS:
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_blend_shape_count():
			_tracks = mesh
			_roll_shapes[0 if String(mesh.mesh.get_blend_shape_name(i)).ends_with("L") else 1] = i
	for side in 2:
		for i in WHEEL_RADII.size():
			_add_part("Wheel%d.%s" % [i, "LR"[side]], side, 1.0 / WHEEL_RADII[i])
	_add_part("Brush", 2, -4.0)
	_treads = AudioStreamPlayer3D.new()
	_treads.stream = SFX_TREADS
	_treads.bus = &"SFX"
	_treads.volume_db = -60.0
	_treads.pitch_scale = 1.5
	_treads.finished.connect(_treads.play)
	add_child(_treads)
	_last = global_transform
	act(&"Idle", 0.0)


func act(clip: StringName, blend: float = 0.15) -> void:
	anim.play(StringName("CLN_" + clip), blend)


func forward() -> Vector3:
	return -global_basis.z


## Where to stand to pick up `body`, a Sprout model lying in the world.
func place_beside(body: Node3D) -> Transform3D:
	return (body.global_transform * BESIDE_BODY * model.transform.affine_inverse()).orthonormalized()


## From here on the body is carried: its clips keep it in the claw.
func take(body: Node3D) -> void:
	body.reparent(model)
	body.transform = BESIDE_BODY.affine_inverse()


## Turns on the spot until it faces `yaw`.
func turn_to(yaw: float, duration: float = 0.0) -> void:
	var by := angle_difference(rotation.y, yaw)
	if absf(by) < 0.01:
		return
	var tw := create_tween()
	tw.tween_property(self, ^"rotation:y", rotation.y + by, duration if duration > 0.0 else 0.35 + absf(by) * 0.55).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Drives straight, backwards with a negative distance.
func roll(distance: float, duration: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, ^"global_position", global_position + forward() * distance, duration).set_trans(Tween.TRANS_SINE)
	await tw.finished


func drive_to(target: Vector3, speed: float = 2.2) -> void:
	var way := target - global_position
	way.y = 0.0
	if way.length() < 0.02:
		return
	act(&"Drive")
	await turn_to(atan2(-way.x, -way.z))
	await roll(way.length(), way.length() / speed + 0.5)


## Lifts what it carries into the chute in front of it.
func dump() -> void:
	act(&"Dump", 0.0)
	var tw := create_tween()
	tw.tween_interval(LETS_GO)
	tw.tween_callback(func() -> void: _clunk(-6.0, 1.5))
	tw.tween_interval(BODY_IS_GONE - LETS_GO)
	tw.tween_callback(chute_fed.emit)
	await anim.animation_finished
	act(&"Idle", 0.2)


func _process(delta: float) -> void:
	var moved := global_position - _last.origin
	var ahead := moved.dot(forward()) / MODEL_SCALE
	var turned := angle_difference(_last.basis.get_euler().y, global_basis.get_euler().y) * HALF_GAUGE
	_last = global_transform
	if moved.length() > 1.0: # Put somewhere else, not driven there.
		return
	_rolled[0] += ahead - turned
	_rolled[1] += ahead + turned
	for side in 2:
		if _roll_shapes[side] >= 0:
			_tracks.set_blend_shape_value(_roll_shapes[side], fposmod(-_rolled[side] / LINK, 1.0))
	for part in _parts:
		var way: float = _rolled[part["side"]] if part["side"] < 2 else _rolled[0] + _rolled[1]
		_skeleton.set_bone_pose_rotation(part["bone"], part["rest"] * Quaternion(part["axis"], fmod(way * part["rate"], TAU)))
	_pace = lerpf(_pace, (absf(ahead - turned) + absf(ahead + turned)) * 0.5 / maxf(delta, 0.001), clampf(delta * 8.0, 0.0, 1.0))
	_treads.volume_db = linear_to_db(clampf(_pace * 0.45, 0.001, 0.5))
	if _pace > 0.05 and not _treads.playing:
		_treads.play()
	elif _pace <= 0.05 and _treads.playing:
		_treads.stop()


func _add_part(bone_name: String, side: int, rate: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var axis := _skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse() * Vector3.RIGHT
	_parts.append({"bone": bone, "side": side, "rate": rate, "axis": axis.normalized(), "rest": _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()})


func _clunk(volume_db: float, pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX_SERVO
	sound.bus = &"SFX"
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
