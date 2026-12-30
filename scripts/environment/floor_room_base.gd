class_name FloorRoomBase
extends Node3D
## Shared lifecycle and gate-lamp wiring for floor rooms across all four floors.

const GATE_TIME := 0.55
const LAMP_LOCKED := Color("#FF2A5F")

@export var dust_color: Color = Color(0.85, 0.80, 0.62, 0.35)
@export var gate_puff_color: Color = Color(0.55, 0.48, 0.40, 0.7)
@export var room_size: Vector2 = Vector2(16, 16)

var _gates: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	var doors := get_node_or_null(^"Doors")
	if doors != null:
		for gate in doors.get_children():
			if String(gate.name).begins_with("Gate_"):
				var lamp := StandardMaterial3D.new()
				lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				lamp.albedo_color = LAMP_LOCKED
				var lamp_mesh := gate.find_child("Gate_Lamps", true, false) as MeshInstance3D
				if lamp_mesh != null:
					lamp_mesh.material_override = lamp
				_gates[String(gate.name).trim_prefix("Gate_")] = {"node": gate, "lamp": lamp, "open": false}
		doors.child_entered_tree.connect(_on_door_added)
	_add_dust()
	WallCutout.attach(self)


func _process(delta: float) -> void:
	_time += delta


## Hook called by RoomRunManager whenever a wave begins in this room.
func on_wave_started() -> void:
	pass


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
		SharedFx.burst(self, root.global_position + Vector3(0.0, 0.3, 0.4), SharedFx.PUFF, gate_puff_color, 6, 1.6, 0.8, 0.8, -0.2)


func _add_dust() -> void:
	var dust := SharedFx.make_particles(SharedFx.GLOW, dust_color, 22, 0.25, 6.0, 0.09, -0.04)
	dust.explosiveness = 0.0
	dust.one_shot = false
	dust.preprocess = 6.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(room_size.x * 0.5, 1.6, room_size.y * 0.5)
	dust.position = Vector3(0.0, 2.0, 0.0)
	add_child(dust)
	dust.emitting = true


func _cast_shadows(branch: Node, on: bool) -> void:
	if branch == null:
		return
	for mesh in branch.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _disable_shadowless_meshes(prefixes: Array[String]) -> void:
	var shell := get_node_or_null(^"Shell")
	if shell == null:
		return
	for node in shell.find_children("*", "MeshInstance3D", true, false):
		for key in prefixes:
			if String(node.name).begins_with(key):
				(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				break
