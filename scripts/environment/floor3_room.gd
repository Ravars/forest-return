class_name Floor3Room
extends Floor1Room
## Life of a Floor 3 room (visuals only): gimballed orrery, sun-sails over the domes below, lily
## chandeliers that chime and sway when a wave drops, drifting lotuses and falling petals.
## Doors work as on Floor 1.

const COLOR_POLLEN := Color(1.0, 0.88, 0.58, 0.55)
const COLOR_PETAL := Color("#F4E8E0")
## Glass, light and scenery below the floor stay out of the shadow pass.
const SHADOWLESS: Array[String] = ["Glass", "Glow", "Lamps", "Windows", "Shafts", "Abyss", "Floor", "LightConduit", "Water"]

var _rings: Array[Node3D] = []
var _sails: Array[Node3D] = []
var _chandeliers: Array[Node3D] = []
var _lotuses: Array[Node3D] = []
var _rush: float = 0.0
var _turn: float = 0.0


func _ready() -> void:
	gate_puff_color = COLOR_POLLEN
	super()
	for child in get_node(^"Animated").get_children():
		var id := String(child.name)
		if id.begins_with("Orrery"):
			for ring: String in ["Ring_A", "Ring_B", "Ring_C"]:
				_rings.append(child.find_child(ring, true, false))
		elif id.begins_with("Sail"):
			_sails.append(child)
		elif id.begins_with("Chandelier"):
			_chandeliers.append(child)
		elif id.begins_with("Lotus"):
			_lotuses.append(child)
	for node in get_node(^"Shell").find_children("*", "MeshInstance3D", true, false):
		for key in SHADOWLESS:
			if String(node.name).begins_with(key):
				(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_petals()


func _process(delta: float) -> void:
	super(delta)
	_rush = move_toward(_rush, 0.0, delta * 0.6)
	_turn += delta * (0.35 + _rush * 2.4)
	for i in _rings.size():
		var ring := _rings[i]
		if ring == null:
			continue
		match i % 3:
			0: ring.rotation = Vector3(0.0, _turn, 0.35)
			1: ring.rotation = Vector3(_turn * 1.4, 0.4, 0.0)
			2: ring.rotation = Vector3(0.5, -_turn * 1.9, _turn * 0.7)
	for sail in _sails:
		sail.rotate_y(delta * (0.25 + _rush * 1.2))
	for i in _chandeliers.size():
		_chandeliers[i].rotation = Vector3(sin(_time * 1.1 + i) * (0.03 + _rush * 0.16), _time * 0.1, cos(_time * 0.9 + i * 1.7) * (0.03 + _rush * 0.16))
	for i in _lotuses.size():
		_lotuses[i].rotation.y = _time * 0.08 + i * 1.3


## A wave is dropping: the lamps swing, the orrery races and petals shake loose over the doors.
func rattle_chutes() -> void:
	_rush = 1.0
	for gate: Dictionary in _gates.values():
		var at := (gate["node"] as Node3D).global_position + Vector3(0.0, 4.6, 0.9)
		CentipedeFx.burst(self, at, CentipedeFx.PETAL, COLOR_PETAL, 12, 3.0, 1.4, 0.26, 2.4, Vector3(0.0, -0.4, 1.0), 60.0)
		CentipedeFx.burst(self, at, CentipedeFx.PUFF, COLOR_POLLEN, 6, 1.6, 0.9, 0.8, -0.2)


func _add_petals() -> void:
	var petals := CentipedeFx.make_particles(CentipedeFx.PETAL, COLOR_PETAL, 14, 0.35, 8.0, 0.17, 0.35)
	petals.explosiveness = 0.0
	petals.one_shot = false
	petals.preprocess = 8.0
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(room_size.x * 0.5, 0.6, room_size.y * 0.5)
	petals.position = Vector3(0.0, 5.0, 0.0)
	add_child(petals)
	petals.emitting = true
