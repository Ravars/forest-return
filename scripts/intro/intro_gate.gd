class_name IntroGate
extends Node3D
## A compactor gate whose jaws open and close by script. Closed, it is a wall.

const TIME := 0.5
const SFX := preload("res://assets/audio/bosses/harvester/harvester_p2_slam_close.wav")
const COLOR_LOCKED := Color("#FF2A5F")
const COLOR_OPEN := Color("#7CF5D0")

@export var open: bool = false

@onready var _upper: Node3D = $Model.find_child("Gate_Upper", true, false)
@onready var _lower: Node3D = $Model.find_child("Gate_Lower", true, false)
@onready var _shape: CollisionShape3D = $Body/Shape

var _lamp := StandardMaterial3D.new()


func _ready() -> void:
	_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	($Model.find_child("Gate_Lamps", true, false) as MeshInstance3D).material_override = _lamp
	_pose(1.0 if open else 0.0)
	_settle()


func set_open(value: bool) -> void:
	if open == value:
		return
	open = value
	var tw := create_tween()
	tw.tween_method(_pose, 0.0 if value else 1.0, 1.0 if value else 0.0, TIME).set_trans(Tween.TRANS_BOUNCE if not value else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_settle()
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX
	sound.bus = &"SFX"
	sound.volume_db = -4.0
	sound.pitch_scale = 1.2 if value else 1.0
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
	CentipedeFx.burst(self, global_position + Vector3.UP * 0.3, CentipedeFx.PUFF, Color(0.5, 0.46, 0.40, 0.7), 8, 1.8, 0.8, 0.8, -0.2)


func _pose(amount: float) -> void:
	_upper.position.y = 1.85 * amount
	_lower.position.y = -1.62 * amount


func _settle() -> void:
	_lamp.albedo_color = COLOR_OPEN if open else COLOR_LOCKED
	_shape.set_deferred(&"disabled", open)
