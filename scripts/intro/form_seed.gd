class_name FormSeed
extends Node3D
## What grows into a form of the player once the Mother Tree has it: glows, turns slowly, leaves a little light behind.

const MODELS := {
	PlayerForms.TANK: preload("res://assets/environment/floor1/kit/F1I_TankSeed.glb"),
	PlayerForms.STALKER: preload("res://assets/environment/floor1/kit/F1I_BambooSeed.glb"),
	PlayerForms.ROSE: preload("res://assets/environment/floor1/kit/F1I_RoseSeed.glb"),
}
## Brighter than the colour the form has in the menus, because these glow.
const LIGHTS := {
	PlayerForms.TANK: Color("#7CF5D0"),
	PlayerForms.STALKER: Color("#FFD071"),
	PlayerForms.ROSE: Color("#FF9FBE"),
}

var form: StringName = PlayerForms.STALKER
var _time: float = 0.0
var _model: Node3D = null


static func make(form_id: StringName) -> FormSeed:
	var fresh := FormSeed.new()
	fresh.form = form_id
	return fresh


func _ready() -> void:
	var color: Color = LIGHTS[form]
	_model = (MODELS[form] as PackedScene).instantiate() as Node3D
	add_child(_model)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	(_model.find_child("Glow", true, false) as MeshInstance3D).material_override = glow
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 3.0
	light.position.y = 0.3
	add_child(light)
	var trail := CentipedeFx.make_particles(CentipedeFx.GLOW, color, 14, 0.3, 0.9, 0.16, -0.5)
	trail.one_shot = false
	trail.explosiveness = 0.0
	trail.position.y = 0.25
	add_child(trail)
	trail.emitting = true


func _process(delta: float) -> void:
	_time += delta
	_model.rotation.y = _time * 1.4
	_model.position.y = sin(_time * 2.6) * 0.05


func fly_to(target: Vector3, seconds: float, arc: float = 0.5) -> void:
	var from := global_position
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: global_position = from.lerp(target, t) + Vector3.UP * sin(t * PI) * arc, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished
