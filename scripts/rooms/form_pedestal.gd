class_name FormPedestal
extends Area3D
## Root ring in the hub where a player can be reborn as another form: stand in it until the ring closes.
## Works the same on keyboard, gamepad and touch because it needs no button.

signal form_taken(player: PlayerBase)

const RING_SHADER := preload("res://assets/vfx/tank/shaders/fx_charge_ring.gdshader")
const MODELS := {
	&"tank_strong": ["res://assets/player/tank/Player_Tank_WithMaul.glb", &"Tank_Idle_Hub", 0.62],
	&"stalker_mid": ["res://assets/player/stalker/P3_TheBambooStalker.glb", &"Stalker_Idle_Hub", 0.88],
	&"rose_fast": ["res://assets/player/rose/P2_TheBriarRose.glb", &"Rose_Idle_Hub", 0.95],
	&"sprout": ["res://assets/player/sprout/P0_TheSprout.glb", &"Sprout_Idle_Hub", 1.12],
}

@export var form_id: StringName = &"rose_fast"
@export_range(0.2, 3.0, 0.1) var hold_time: float = 0.9
@export var radius: float = 1.0
## What the statue stands on is this high.
@export var stand_height: float = 0.0
@export var label_at: Vector3 = Vector3(0.0, 2.3, -1.9)

var _visitor: PlayerBase = null
var _progress: float = 0.0
var _ring_material: ShaderMaterial = null
var _visuals_root: Node3D = null
var _built_unlocked: int = -1
var _built_rescued: int = -1


func _ready() -> void:
	add_to_group(&"form_pedestals")
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius * 0.8
	cylinder.height = 2.0
	shape.shape = cylinder
	shape.position.y = 1.0
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	refresh()


func refresh() -> void:
	var unlocked_now := 1 if PlayerForms.is_unlocked(form_id) else 0
	var rescued_now := 1 if IntroState.is_rescued() else 0
	if unlocked_now == _built_unlocked and rescued_now == _built_rescued:
		return
	_built_unlocked = unlocked_now
	_built_rescued = rescued_now
	if _visuals_root != null:
		remove_child(_visuals_root)
		_visuals_root.queue_free()
		_visuals_root = null
	_ring_material = null
	_visuals_root = Node3D.new()
	_visuals_root.name = "Visuals"
	add_child(_visuals_root)
	if unlocked_now == 0:
		_sleep()
		return
	visible = true
	set_physics_process(true)
	set_deferred(&"monitoring", true)
	_build_visuals()


func _physics_process(delta: float) -> void:
	var waiting := is_instance_valid(_visitor) and _visitor.is_inside_tree() and not _visitor.health.is_dead
	_progress = clampf(_progress + (delta if waiting else -delta * 2.0) / hold_time, 0.0, 1.0)
	if _ring_material != null:
		_ring_material.set_shader_parameter(&"fill", _progress)
	if waiting and _progress >= 1.0:
		_give_form(_visitor)


func _give_form(player: PlayerBase) -> void:
	_visitor = null
	_progress = 0.0
	PlayerForms.select(player.player_index, form_id)
	var fresh := PlayerForms.swap(player, form_id)
	fresh.state_machine.transition_to(&"Rebirth_Rise", {}, true)
	form_taken.emit(fresh)


func _on_body_entered(body: Node3D) -> void:
	if not PlayerForms.is_unlocked(form_id):
		return
	var player := body as PlayerBase
	if player != null and player.stats.form_id != form_id:
		_visitor = player


func _on_body_exited(body: Node3D) -> void:
	if body == _visitor:
		_visitor = null


## Not earned yet. Nothing at all before the first form; after it, a dark ring that says how to wake it.
func _sleep() -> void:
	_visitor = null
	_progress = 0.0
	set_physics_process(false)
	set_deferred(&"monitoring", false)
	visible = IntroState.is_rescued()
	var ring := CentipedeFx.ground_quad(_visuals_root, global_position + Vector3.UP * 0.03, radius * 1.25, RING_SHADER)
	var material := ring.material_override as ShaderMaterial
	material.set_shader_parameter(&"color", Color(0.20, 0.26, 0.24))
	material.set_shader_parameter(&"sap", Color(0.30, 0.38, 0.34))
	material.set_shader_parameter(&"fill", 0.0)
	_add_label("?\n%s" % PlayerForms.HINTS.get(form_id, ""), Color(0.62, 0.70, 0.66), Vector3(0.0, 1.0, 0.0))


func _build_visuals() -> void:
	var color: Color = PlayerForms.INFO[form_id]["color"]
	var briar := CentipedeFx.ground_quad(_visuals_root, global_position + Vector3.UP * 0.03, radius * 1.5, RoseFx.MANDALA_SHADER)
	var briar_material := briar.material_override as ShaderMaterial
	briar_material.set_shader_parameter(&"reach", 1.0)
	briar_material.set_shader_parameter(&"fade", 0.0)
	briar_material.set_shader_parameter(&"blossom", color)
	var ring := CentipedeFx.ground_quad(_visuals_root, global_position + Vector3.UP * 0.04, radius * 1.25, RING_SHADER)
	_ring_material = ring.material_override as ShaderMaterial
	_ring_material.set_shader_parameter(&"color", color)
	_ring_material.set_shader_parameter(&"sap", color.lightened(0.4))

	var model: Array = MODELS[form_id]
	var statue := (load(model[0]) as PackedScene).instantiate() as Node3D
	_visuals_root.add_child(statue)
	statue.position = Vector3(0.0, stand_height, -1.9)
	statue.scale = Vector3.ONE * float(model[2])
	for part: MeshInstance3D in statue.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Four whole heroes drawn twice is too much for a phone.
	var anim := statue.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	anim.get_animation(model[1]).loop_mode = Animation.LOOP_LINEAR
	anim.play(model[1])

	_add_label("%s\n%s" % [PlayerForms.INFO[form_id]["title"], PlayerForms.INFO[form_id]["role"]], color, label_at)


func _add_label(text: String, color: Color, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 12
	label.pixel_size = 0.006
	label.modulate = color
	label.position = at
	_visuals_root.add_child(label)
