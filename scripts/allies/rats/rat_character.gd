@tool
class_name RatCharacter
extends Node3D
## The look of one rat: skeleton, merged clothes, items in the hands and the shared clips. Holds no gameplay,
## so it can sit under an NPC, a fighting ally or a cutscene. Faces -Z.

signal clip_finished(clip: StringName)

const SOCKETS: Dictionary[StringName, String] = {&"right_hand": "Prop.R", &"left_hand": "Prop.L", &"on_back": "Prop.Back", &"on_belt": "Prop.Belt"}
const RUN_FROM := 2.0

@export var outfit: RatOutfit:
	set(value):
		if outfit != null and outfit.changed.is_connected(_queue_rebuild):
			outfit.changed.disconnect(_queue_rebuild)
		outfit = value
		if outfit != null:
			outfit.changed.connect(_queue_rebuild)
		_queue_rebuild()

var animation_player: AnimationPlayer = null
var skeleton: Skeleton3D = null
var body: MeshInstance3D = null
var _rig: Node3D = null
var _sockets: Dictionary[StringName, BoneAttachment3D] = {}
var _held: Dictionary[StringName, StringName] = {}
var _queued: bool = false


func _ready() -> void:
	rebuild()


func _queue_rebuild() -> void:
	if is_node_ready() and not _queued:
		_queued = true
		rebuild.call_deferred()


func rebuild() -> void:
	_queued = false
	if outfit == null:
		return
	if _rig == null:
		_rig = RatKit.make_rig()
		add_child(_rig, false, Node.INTERNAL_MODE_FRONT)
		skeleton = _rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		animation_player = _rig.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		animation_player.animation_finished.connect(func(clip: StringName) -> void: clip_finished.emit(StringName(String(clip).trim_prefix(RatKit.CLIP_PREFIX))))
		body = MeshInstance3D.new()
		skeleton.add_child(body)
		body.skin = RatKit.get_skin()
		body.skeleton = NodePath("..")
	_rig.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * outfit.height), Vector3.ZERO)
	body.mesh = RatKit.build_mesh(outfit)
	for slot in SOCKETS:
		set_item(slot, outfit.get(slot))
	play(outfit.idle_clip, 0.0)
	animation_player.seek(randf() * animation_player.current_animation_length, true)


## Puts a prop (or nothing) in &"right_hand", &"left_hand", &"on_back" or &"on_belt".
func set_item(slot: StringName, prop_name: StringName) -> void:
	_held[slot] = prop_name
	var socket := get_socket(slot)
	for child in socket.get_children():
		if child.has_meta(&"rat_item"):
			child.free()
	if prop_name == &"":
		return
	var item := MeshInstance3D.new()
	item.mesh = RatKit.build_prop(prop_name, outfit)
	item.set_meta(&"rat_item", true)
	socket.add_child(item)


func get_item(slot: StringName) -> StringName:
	return _held.get(slot, &"")


## Attach effects or hitboxes here; the node follows the bone. Local +Y runs along the held item, +Z is its front.
func get_socket(slot: StringName) -> BoneAttachment3D:
	if not _sockets.has(slot):
		var socket := BoneAttachment3D.new()
		skeleton.add_child(socket)
		socket.bone_name = SOCKETS[slot]
		_sockets[slot] = socket
	return _sockets[slot]


func has_clip(clip: StringName) -> bool:
	return RatKit.get_clip_names().has(clip)


func play(clip: StringName, blend: float = 0.15, speed: float = 1.0) -> void:
	if animation_player != null and has_clip(clip):
		animation_player.play(RatKit.CLIP_PREFIX + clip, blend, speed)


func get_clip() -> StringName:
	return StringName(String(animation_player.current_animation).trim_prefix(RatKit.CLIP_PREFIX)) if animation_player != null else &""


func get_clip_length(clip: StringName) -> float:
	return animation_player.get_animation(RatKit.CLIP_PREFIX + clip).length


## Idle, walk or run for a ground speed in metres per second, with the arms suited to what the rat holds.
func play_move(ground_speed: float) -> void:
	if ground_speed < 0.1:
		play(outfit.idle_clip)
		return
	var running := ground_speed > RUN_FROM
	var suffix: String = ["", "_Carry", "_Armed"][outfit.hands]
	var natural := (2.06 if running else 0.55) * outfit.height
	play(StringName(("Run" if running else "Walk") + suffix), 0.15, clampf(ground_speed / natural, 0.6, 2.4))
