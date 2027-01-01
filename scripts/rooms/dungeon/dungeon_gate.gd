class_name DungeonGate
extends StaticBody3D
## The gate inside a big room. One lamp per fuse that holds it, and it opens when all of them are out.

signal opened

const MODEL := preload("res://assets/environment/floor1/kit/F1P_CompactorGate.glb")
const SFX_OPEN := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const COLOR_LOCKED := Color("#FF2A5F")
const COLOR_FREE := Color("#58D8A4")
const OPEN_TIME := 0.9

var is_open: bool = false

var _model: Node3D = null
var _frame_lamp: StandardMaterial3D = null
var _lamps: Array[StandardMaterial3D] = []


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 5.0, 0.8)
	shape.shape = box
	shape.position.y = 2.5
	add_child(shape)
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	_frame_lamp = _make_light(COLOR_LOCKED)
	var frame := _model.find_child("Gate_Lamps", true, false) as MeshInstance3D
	if frame != null:
		frame.material_override = _frame_lamp


func set_lock_count(count: int) -> void:
	for i in count:
		var lamp := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.24
		mesh.height = 0.48
		lamp.mesh = mesh
		var light := _make_light(COLOR_LOCKED)
		lamp.material_override = light
		lamp.position = Vector3((i - (count - 1) * 0.5) * 0.85, 2.7, 0.95)
		add_child(lamp)
		_lamps.append(light)


func show_progress(done: int) -> void:
	for i in _lamps.size():
		_lamps[i].albedo_color = COLOR_FREE if i < done else COLOR_LOCKED


func open() -> void:
	if is_open:
		return
	is_open = true
	show_progress(_lamps.size())
	_frame_lamp.albedo_color = COLOR_FREE
	set_deferred(&"collision_layer", 0)
	var upper := _model.find_child("Gate_Upper", true, false) as Node3D
	var lower := _model.find_child("Gate_Lower", true, false) as Node3D
	var slide := create_tween().set_parallel()
	slide.tween_property(upper, ^"position:y", 1.85, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slide.tween_property(lower, ^"position:y", -1.62, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node in get_children():
		if node is MeshInstance3D: # The lock lamps hang on the half that goes up.
			slide.tween_property(node, ^"position:y", 4.5, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SharedFx.dust_ring(get_parent(), global_position + Vector3.UP * 0.1, 1.6, Color(0.55, 0.48, 0.40, 0.8), 14, 2.6)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX_OPEN
	sound.pitch_scale = 0.6
	sound.bus = &"Impacts"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
	opened.emit()


func _make_light(color: Color) -> StandardMaterial3D:
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = color
	return light
