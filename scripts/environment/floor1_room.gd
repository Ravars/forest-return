class_name Floor1Room
extends Node3D
## Life of a Floor 1 room (visuals only): gates that slam and open, chute flaps that rattle when a
## wave drops, turning fans, a running conveyor, a swinging claw, floating dust.

const GATE_TIME := 0.55
const LAMP_LOCKED := Color("#FF2A5F")

@export var dust_color: Color = Color(0.85, 0.80, 0.62, 0.35)
@export var gate_puff_color: Color = Color(0.55, 0.48, 0.40, 0.7)
@export var room_size: Vector2 = Vector2(16, 16)
@export var conveyor_speed: float = 0.7

var _gates: Dictionary = {}
var _fans: Array[Node3D] = []
var _bales: Array[Node3D] = []
var _flaps: Array[Node3D] = []
var _claw: Node3D = null
var _time: float = 0.0


func _ready() -> void:
	for gate in get_node(^"Doors").get_children():
		if String(gate.name).begins_with("Gate_"):
			var lamp := StandardMaterial3D.new()
			lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lamp.albedo_color = LAMP_LOCKED
			(gate.find_child("Gate_Lamps", true, false) as MeshInstance3D).material_override = lamp
			_gates[String(gate.name).trim_prefix("Gate_")] = {"node": gate, "lamp": lamp, "open": false}
	get_node(^"Doors").child_entered_tree.connect(_on_door_added)
	var animated := get_node_or_null(^"Animated")
	if animated != null:
		for child in animated.get_children():
			var id := String(child.name)
			if id.begins_with("Fan"):
				_fans.append(child)
			elif id.begins_with("Bale"):
				_bales.append(child)
			elif id.begins_with("Flap"):
				_flaps.append(child)
			elif id.begins_with("Claw"):
				_claw = child.find_child("Claw", true, false)
	_add_dust()


func _process(delta: float) -> void:
	_time += delta
	for fan in _fans:
		fan.rotate_y(delta * 2.6)
	for bale in _bales:
		bale.position.x = wrapf(bale.position.x + conveyor_speed * delta, -3.4, 3.4)
	if _claw != null:
		_claw.rotation = Vector3(sin(_time * 0.9) * 0.06, _time * 0.12, sin(_time * 1.3) * 0.05)


## Hook called by RoomRunManager whenever a wave begins in this room.
func on_wave_started() -> void:
	rattle_chutes()


## Chute covers clatter as scrap (and enemies) tumble down.
func rattle_chutes() -> void:
	for flap in _flaps:
		var tw := flap.create_tween()
		for angle: float in [0.9, 0.15, 0.55, 0.05, 0.25, 0.0]:
			tw.tween_property(flap, ^"rotation:x", -angle, 0.09).set_trans(Tween.TRANS_SINE)
		CentipedeFx.burst(self, flap.global_position + Vector3(0.0, -1.2, 0.7), CentipedeFx.SHARD, Color("#8A6A50"), 8, 4.0, 0.7, 0.24, 14.0)
		CentipedeFx.burst(self, flap.global_position + Vector3(0.0, -1.4, 0.8), CentipedeFx.PUFF, Color(0.5, 0.44, 0.36, 0.7), 5, 1.4, 0.9, 0.8, -0.4)


func is_gate_open(door_id: StringName) -> bool:
	return _gates.has(String(door_id)) and bool(_gates[String(door_id)]["open"])


func _on_door_added(node: Node) -> void:
	var door := node as RoomExitDoor
	if door != null:
		door.look_changed.connect(_on_door_look.bind(String(door.door_id)))


func _on_door_look(unlocked: bool, color: Color, id: String) -> void:
	if not _gates.has(id):
		return
	var gate: Dictionary = _gates[id]
	(gate["lamp"] as StandardMaterial3D).albedo_color = color
	if gate["open"] == unlocked:
		return
	gate["open"] = unlocked
	var root := gate["node"] as Node3D
	var upper := root.find_child("Gate_Upper", true, false) as Node3D
	var lower := root.find_child("Gate_Lower", true, false) as Node3D
	var tw := root.create_tween().set_parallel()
	tw.tween_property(upper, ^"position:y", 1.85 if unlocked else 0.0, GATE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lower, ^"position:y", -1.62 if unlocked else 0.0, GATE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_inside_tree():
		CentipedeFx.burst(self, root.global_position + Vector3(0.0, 0.3, 0.4), CentipedeFx.PUFF, gate_puff_color, 6, 1.6, 0.8, 0.8, -0.2)


func _add_dust() -> void:
	var dust := CentipedeFx.make_particles(CentipedeFx.GLOW, dust_color, 22, 0.25, 6.0, 0.09, -0.04)
	dust.explosiveness = 0.0
	dust.one_shot = false
	dust.preprocess = 6.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(room_size.x * 0.5, 1.6, room_size.y * 0.5)
	dust.position = Vector3(0.0, 2.0, 0.0)
	add_child(dust)
	dust.emitting = true
