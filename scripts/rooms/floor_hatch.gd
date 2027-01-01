class_name FloorHatch
extends Node3D
## A lift hatch in the floor: it warns with red lights, opens, and brings one robot up. Used for ambushes, so they
## look different from the waves that drop from the ceiling. EnemyCeilingDropSpawner runs it.

const HALF := 1.15
const PIT_Y := 0.03
const LIFT_DEPTH := 2.6
const OPEN_TIME := 0.24
const RISE_TIME := 0.62
const CLOSE_TIME := 0.3
const BLINKS := 4
const COLOR_STEEL := Color("#4B3B30")
const COLOR_STRIPE := Color("#E5B526")
const COLOR_LIGHT := Color("#FF3B2A")
const SFX_CLANK := preload("res://assets/audio/hub/hub_elevator_clank.wav")

var _doors: Array[Node3D] = []
var _disc: MeshInstance3D = null
var _light := StandardMaterial3D.new()


func _ready() -> void:
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light.albedo_color = COLOR_LIGHT
	var steel := _make_material(COLOR_STEEL)
	var stripe := _make_material(COLOR_STRIPE)
	# Hides whatever still waits under the floor.
	var pit := StandardMaterial3D.new()
	pit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pit.albedo_color = Color("#0B0807")
	_add_box(self, Vector3(HALF * 2.0, 0.02, HALF * 2.0), Vector3(0.0, PIT_Y, 0.0), pit)
	for side: float in [-1.0, 1.0]:
		_add_box(self, Vector3(HALF * 2.0 + 0.3, 0.1, 0.14), Vector3(0.0, 0.05, side * (HALF + 0.07)), steel)
		_add_box(self, Vector3(0.14, 0.1, HALF * 2.0), Vector3(side * (HALF + 0.07), 0.05, 0.0), steel)
		for end: float in [-1.0, 1.0]:
			_add_box(self, Vector3(0.24, 0.16, 0.24), Vector3(side * (HALF + 0.07), 0.09, end * (HALF + 0.07)), _light)
		var door := Node3D.new()
		door.position = Vector3(side * HALF * 0.5, 0.07, 0.0)
		add_child(door)
		_add_box(door, Vector3(HALF, 0.05, HALF * 2.0), Vector3.ZERO, steel)
		_add_box(door, Vector3(0.12, 0.06, HALF * 2.0), Vector3(-side * (HALF * 0.5 - 0.06), 0.0, 0.0), stripe)
		_doors.append(door)


## The frame pushes out of the floor and its lights blink faster and faster.
func warn(duration: float) -> void:
	scale = Vector3(0.6, 0.05, 0.6)
	create_tween().tween_property(self, ^"scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SharedFx.dust_ring(get_parent(), global_position + Vector3.UP * 0.1, HALF, Color(0.55, 0.48, 0.40, 0.8), 12, 2.2)
	# Beside the hatch, not inside it: the scale above would lift it off the floor.
	_disc = SharedFx.telegraph(get_parent(), global_position + Vector3.UP * 0.13, HALF + 0.55, duration, COLOR_LIGHT)
	_play(-9.0, 1.35)
	var blink := create_tween()
	for i in BLINKS:
		var half := duration / BLINKS * lerpf(0.65, 0.35, float(i) / (BLINKS - 1))
		blink.tween_property(_light, ^"albedo_color", COLOR_LIGHT.darkened(0.75), half)
		blink.tween_property(_light, ^"albedo_color", COLOR_LIGHT.lightened(0.25), half)


func open() -> void:
	_free_disc()
	_play(-3.0, 0.95)
	SharedFx.column(get_parent(), global_position + Vector3.UP * 0.05, HALF * 0.8, HALF * 1.25, 3.0, COLOR_LIGHT, 0.0, OPEN_TIME + RISE_TIME)
	SharedFx.burst(get_parent(), global_position + Vector3.UP * 0.2, SharedFx.PUFF, Color(0.85, 0.82, 0.76, 0.7), 10, 3.2, 0.7, 0.8, -1.5)
	_slide_doors(0.97, 0.06, OPEN_TIME, Tween.TRANS_CUBIC)


## The robot is up: the doors shut under it and the hatch sinks back.
func close() -> void:
	_slide_doors(0.5, 1.0, CLOSE_TIME, Tween.TRANS_QUAD)
	var away := create_tween()
	away.tween_interval(CLOSE_TIME + 0.15)
	away.tween_property(self, ^"scale", Vector3(0.9, 0.02, 0.9), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	away.tween_callback(queue_free)


func _exit_tree() -> void:
	_free_disc()


func _free_disc() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = null


## The doors fold into the frame as they slide.
func _slide_doors(to: float, width: float, duration: float, curve: Tween.TransitionType) -> void:
	var slide := create_tween().set_parallel(true)
	for door in _doors:
		slide.tween_property(door, ^"position:x", signf(door.position.x) * HALF * to, duration).set_trans(curve).set_ease(Tween.EASE_OUT)
		slide.tween_property(door, ^"scale:x", width, duration).set_trans(curve).set_ease(Tween.EASE_OUT)


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.3
	material.roughness = 0.6
	return material


func _add_box(host: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = material
	part.position = at
	host.add_child(part)


func _play(volume: float, pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX_CLANK
	sound.volume_db = volume
	sound.pitch_scale = pitch
	sound.bus = &"Impacts"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
