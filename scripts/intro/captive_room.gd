class_name CaptiveRoom
extends Node3D
## The last room of the rescue: a captive behind glass, and the chute that leads home.

@onready var pod: CaptivePod = $CaptivePod
@onready var chute: Marker3D = $ChuteMark


func _ready() -> void:
	var lamp := StandardMaterial3D.new()
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.albedo_color = IntroGate.COLOR_LOCKED
	for gate: Node3D in [$EntryGate, $RobotGate]:
		(gate.find_child("Gate_Lamps", true, false) as MeshInstance3D).material_override = lamp
