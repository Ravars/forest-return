class_name HubGaugeSpot
extends Node3D
## The Pressure Gauge beside the way up: a boiler with a dial. Only there once the last boss was beaten. Pressing
## interact opens the valves. HubLife puts it there.

signal screen_toggled(open: bool)

const SCREEN_SCENE := preload("res://scenes/ui/screens/pressure_screen.tscn")
const COLOR_IRON := Color("#5B4A3E")
const COLOR_BRASS := Color("#B8924A")
## The needle swings from one end to the other, in degrees.
const NEEDLE_RANGE := 120.0

var screen: PressureScreen = null
var is_open: bool = false

var _needle: Node3D = null
var _paused_by_us: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	var prompt := DungeonPrompt.new()
	prompt.text = "PRESSURE"
	prompt.radius = 2.0
	prompt.label_height = 3.0
	prompt.process_mode = Node.PROCESS_MODE_PAUSABLE
	prompt.used.connect(open)
	add_child(prompt)
	refresh()


func refresh() -> void:
	if _needle == null:
		return # Not in the hub yet; _ready() calls this again.
	var most := 0
	for valve in RunPressure.ORDER:
		most += RunPressure.most(valve) * int(RunPressure.INFO[valve]["worth"])
	var share := float(RunPressure.total()) / most
	create_tween().tween_property(_needle, ^"rotation:z", deg_to_rad(lerpf(NEEDLE_RANGE, -NEEDLE_RANGE, share)), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func open(player: PlayerBase) -> void:
	if is_open or get_tree().paused:
		return
	is_open = true
	var touch := player.input_controller.touch_controls_active # Before the screen hides the touch controls.
	if screen == null:
		screen = SCREEN_SCENE.instantiate() as PressureScreen
		screen.visible = false
		add_child(screen)
		screen.valve_turned.connect(func(valve: StringName) -> void:
			RunPressure.turn(valve)
			UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -2.0)
			refresh()
			screen.refresh())
	get_tree().paused = true
	_paused_by_us = true
	player.input_controller.clear_virtual_inputs()
	screen_toggled.emit(true)
	var forms: Array[StringName] = []
	for each in CoopPlayerSpawner.get_all_players(self):
		forms.append(each.stats.form_id)
	screen.present(forms, touch)
	await screen.left
	# The press that closed the screen must not also swing or dash.
	await get_tree().process_frame
	_close()


func _close() -> void:
	screen.visible = false
	is_open = false
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false
	screen_toggled.emit(false)


func _exit_tree() -> void:
	if _paused_by_us:
		get_tree().paused = false


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var block := CylinderShape3D.new()
	block.radius = 0.6
	block.height = 2.0
	shape.shape = block
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)
	_cylinder(0.55, 1.5, Vector3(0.0, 0.75, 0.0), COLOR_IRON)
	for y: float in [0.12, 0.75, 1.42]:
		_cylinder(0.6, 0.09, Vector3(0.0, y, 0.0), COLOR_BRASS)
	_cylinder(0.14, 1.0, Vector3(0.0, 1.9, -0.1), COLOR_IRON)
	# The dial leans back towards the camera.
	var dial := Node3D.new()
	dial.position = Vector3(0.0, 1.95, 0.15)
	dial.rotation_degrees.x = -35.0
	add_child(dial)
	_cylinder(0.58, 0.14, Vector3.ZERO, COLOR_BRASS, dial).rotation_degrees.x = 90.0
	_cylinder(0.48, 0.16, Vector3.ZERO, Color("#8F866C"), dial).rotation_degrees.x = 90.0
	_needle = Node3D.new()
	_needle.position.z = 0.1
	_needle.rotation_degrees.z = NEEDLE_RANGE
	dial.add_child(_needle)
	var hand := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.42, 0.03)
	hand.mesh = box
	hand.position.y = 0.17
	hand.material_override = _paint(Color("#D91E41"))
	_needle.add_child(hand)
	# A wheel to turn, on the front.
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.28
	wheel.mesh = torus
	wheel.position = Vector3(0.0, 0.85, 0.66)
	wheel.rotation_degrees.x = 90.0
	wheel.material_override = _paint(Color("#C23B2B"))
	add_child(wheel)


func _cylinder(radius: float, height: float, at: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	part.mesh = mesh
	part.position = at
	part.material_override = _paint(color)
	parent.add_child(part)
	return part


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.7
	return paint
