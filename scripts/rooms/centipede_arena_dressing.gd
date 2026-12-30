class_name CentipedeArenaDressing
extends Node3D
## Makes the Floor 2 boss arena react to the fight (visuals only, no gameplay rules):
## sap channels speed up in phase 2, the north-west vat shatters, the lift lamps turn green
## and the freed plant blooms on its pedestal once the boss is defeated.

const SAP_SHADER := preload("res://assets/vfx/centipede/shaders/fx_sap_flow.gdshader")
const FLUID_SHADER := preload("res://assets/vfx/centipede/shaders/fx_tank_fluid.gdshader")
const COLOR_LIFT_LOCKED := Color("#FF2A5F")
const COLOR_LIFT_OPEN := Color("#4DFF33")
const COLOR_SAP := Color("#4DFFBE")
const COLOR_ACID := Color("#AEE81E")
const VAT_BREAK_RADIUS := 3.4

@onready var _arena: Node3D = $Arena
@onready var _hatch_light: OmniLight3D = $Lights/HatchLight
@onready var _engine_light: OmniLight3D = $Lights/EngineLight
@onready var _lift_light: OmniLight3D = $Lights/LiftLight
@onready var _bloom_light: OmniLight3D = $Lights/BloomLight

var boss: ConduitCentipedeBoss = null
var vat_broken: bool = false
var liberated: bool = false

var _sap_material: ShaderMaterial = null
var _lamp_material: StandardMaterial3D = null
var _energy: float = 0.42
var _energy_target: float = 0.42
var _time: float = 0.0


func _ready() -> void:
	_sap_material = ShaderMaterial.new()
	_sap_material.shader = SAP_SHADER
	_sap_material.set_shader_parameter(&"energy", _energy)
	var channels := _mesh(&"Arena_SapChannels")
	if channels != null:
		channels.material_override = _sap_material

	var fluid_material := ShaderMaterial.new()
	fluid_material.shader = FLUID_SHADER
	for fluid: StringName in [&"Arena_VatFluid", &"Pillar_3_Fluid"]:
		var tank := _mesh(fluid)
		if tank != null:
			tank.material_override = fluid_material

	_lamp_material = StandardMaterial3D.new()
	_lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lamp := _mesh(&"Lift_Lamp")
	if lamp != null:
		lamp.material_override = _lamp_material
	_set_lift_color(COLOR_LIFT_LOCKED)

	for hidden: StringName in [&"Bloom_Plant", &"Bloom_FloorVines", &"Pillar_3_Shards"]:
		var mesh := _mesh(hidden)
		if mesh != null:
			mesh.visible = false
	for mesh: Node in _arena.find_children("*", "MeshInstance3D", true, false):
		var n := String(mesh.name)
		# Only solid silhouettes cast shadows; glass, glow, floor and foliage skip the shadow pass.
		if not (n.ends_with("_Body") or n == "Arena_Shell" or n == "Bloom_Plant"):
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	child_entered_tree.connect(_on_child_entered)
	# The arena is still adding its children at this point.
	WallCutout.attach.call_deferred(_arena)


func _process(delta: float) -> void:
	_time += delta
	if not is_equal_approx(_energy, _energy_target):
		_energy = move_toward(_energy, _energy_target, delta * 0.8)
		_sap_material.set_shader_parameter(&"energy", _energy)
	var beat := pow(0.5 + 0.5 * sin(_time * (2.2 if _energy_target < 0.6 else 4.4)), 3.0)
	_engine_light.light_energy = 1.5 + beat * 1.1
	_hatch_light.light_energy = _energy * (0.6 + beat * 0.8)


func _physics_process(_delta: float) -> void:
	if vat_broken or boss == null or not is_instance_valid(boss):
		return
	if boss.mandible_hitbox == null:
		return
	var state := boss.state_machine.get_current_state_name()
	if not state in [&"Mandible_SnapLunge", &"TailPincer_Sweep", &"PipeErupt_Ambush", &"Slither_Rush", &"Wall_Crash"]:
		return
	var vat := _mesh(&"Pillar_3_Body")
	if vat != null and boss.global_position.distance_to(vat.global_position) < VAT_BREAK_RADIUS:
		break_vat()


func break_vat() -> void:
	if vat_broken:
		return
	vat_broken = true
	for gone: StringName in [&"Pillar_3_Glass", &"Pillar_3_Fluid"]:
		var mesh := _mesh(gone)
		if mesh != null:
			mesh.visible = false
	var shards := _mesh(&"Pillar_3_Shards")
	if shards != null:
		shards.visible = true
		var at := shards.global_position
		CentipedeFx.burst(self, at + Vector3(0, 1.8, 0), CentipedeFx.SHARD, Color("#BFF5EA"), 26, 6.5, 0.8, 0.30, 16.0)
		CentipedeFx.burst(self, at + Vector3(0, 1.4, 0), CentipedeFx.DROP, COLOR_SAP, 18, 5.0, 0.7, 0.24, 14.0)
		CentipedeFx.puddle(self, at + Vector3(0.9, 0.0, 0.9), 1.9, 9.0, COLOR_SAP, Color("#235A4E"), 0.55)


func _on_child_entered(node: Node) -> void:
	if boss != null or not (node is ConduitCentipedeBoss):
		return
	boss = node as ConduitCentipedeBoss
	boss.phase2_started.connect(_on_phase2)
	boss.frenzy_started.connect(_on_frenzy)
	boss.plant_liberated.connect(_on_liberated)


func _on_phase2() -> void:
	_energy_target = 1.0
	_hatch_light.light_color = COLOR_ACID.lerp(COLOR_SAP, 0.4)
	break_vat()


func _on_frenzy() -> void:
	_energy_target = 1.35
	_hatch_light.light_color = Color("#FF7A2C")
	_engine_light.light_color = Color("#FF9E2C")


func _on_liberated(defeated: ConduitCentipedeBoss) -> void:
	if liberated:
		return
	liberated = true
	break_vat()
	_energy_target = 0.75
	_set_lift_color(COLOR_LIFT_OPEN)
	if not defeated.frees_plant:
		return
	_grow(&"Bloom_Plant", 1.1, Tween.TRANS_BACK)
	_grow(&"Bloom_FloorVines", 1.9, Tween.TRANS_CUBIC)

	var pedestal := _mesh(&"Bloom_Plant")
	if pedestal == null:
		return
	var at := pedestal.global_position
	CentipedeFx.burst(self, at + Vector3(0, 1.6, 0), CentipedeFx.PETAL, Color("#FFF1C0"), 30, 3.4, 2.6, 0.26, -0.6)
	CentipedeFx.shockwave(self, Vector3(at.x, 0.06, at.z), 9.0, Color("#4DFF8A"), 1.1)
	var ray := CentipedeFx.column(self, Vector3(at.x, 0.0, at.z), 1.5, 2.6, 8.0, Color("#FFE9A8"), 1.0)
	ray.name = "BloomGodRay"
	var tween := create_tween()
	tween.tween_property(_bloom_light, "light_energy", 2.6, 1.2)


func _grow(mesh_name: StringName, duration: float, trans: Tween.TransitionType) -> void:
	var mesh := _mesh(mesh_name)
	if mesh == null:
		return
	mesh.visible = true
	mesh.scale = Vector3.ONE * 0.02
	create_tween().tween_property(mesh, "scale", Vector3.ONE, duration)\
		.set_trans(trans).set_ease(Tween.EASE_OUT)


func _set_lift_color(color: Color) -> void:
	_lamp_material.albedo_color = color
	_lift_light.light_color = color


func _mesh(mesh_name: StringName) -> MeshInstance3D:
	return _arena.find_child(String(mesh_name), true, false) as MeshInstance3D
