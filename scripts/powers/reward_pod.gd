class_name RewardPod
extends Area3D
## The reward a cleared room leaves behind. Walk into it to open it.

signal claimed(pod: RewardPod)

const ARM_DELAY := 0.7
const HOVER_HEIGHT := 1.25

var reward: Dictionary = {} # {"id": StringName, "min_level": int}

var _age: float = 0.0
var _done: bool = false
var _model: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	shape.position.y = 0.8
	add_child(shape)
	_build(RunRewards.INFO[reward["id"]])


func _physics_process(delta: float) -> void:
	_age += delta
	_model.position.y = HOVER_HEIGHT + sin(_age * 2.4) * 0.1
	if _done or _age < ARM_DELAY:
		return
	for body in get_overlapping_bodies():
		if body is PlayerTank and not (body as PlayerTank).health.is_dead:
			claim()
			return


func claim() -> void:
	if _done:
		return
	_done = true
	var info: Dictionary = RunRewards.INFO[reward["id"]]
	CentipedeFx.shockwave(get_parent(), global_position, 2.0, info["color"], 0.4)
	CentipedeFx.burst(get_parent(), global_position + Vector3.UP, CentipedeFx.PETAL, info["color"], 14, 4.5, 0.6, 0.2, 3.0)
	claimed.emit(self)
	queue_free()


func _build(info: Dictionary) -> void:
	var color: Color = info["color"]
	_model = Node3D.new()
	add_child(_model)
	var glow := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	sphere.radial_segments = 20
	sphere.rings = 10
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(color, 0.28)
	sphere.material = glass
	glow.mesh = sphere
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(glow)
	_model.add_child(make_icon(info["icon"], 0.8))
	var label := make_label(info["title"], color)
	label.position.y = 2.15
	add_child(label)
	var disc := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 0.95
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = color
	ring.material = ring_mat
	disc.mesh = ring
	disc.scale.y = 0.25
	disc.position.y = 0.05
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, ^"scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shared with the doors, so a reward looks the same in both places.
static func make_icon(texture: Texture2D, size: float) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.texture = texture
	icon.pixel_size = size / float(texture.get_width())
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.render_priority = 2
	return icon


static func make_label(text: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 64
	label.outline_size = 18
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	return label
