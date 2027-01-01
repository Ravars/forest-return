class_name DungeonFuse
extends StaticBody3D
## A fuse box that keeps a gate shut. Two hits break it, but only once the robots of its zone are gone.

signal broken(fuse: DungeonFuse)

const HITS := 2
const COLOR_LIVE := Color("#FF9E2C")
const COLOR_DEAD := Color("#58D8A4")
const COLOR_CASE := Color("#5B5F55")
const SFX_RING := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const SFX_BREAK := preload("res://assets/audio/shared/shared_glass_shatter.wav")

## The zone that guards it.
@export var zone_id: StringName = &""

var is_guarded: bool = true
var is_broken: bool = false

var _hits_left: int = HITS
var _model: Node3D = null
var _tubes: Array[MeshInstance3D] = []
var _lamp: OmniLight3D = null
var _sign: Label3D = null
var _hurtbox: Hurtbox3D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group(&"cover")
	add_child(_make_shape(Vector3(1.5, 2.0, 0.8)))
	_hurtbox = Hurtbox3D.new()
	_hurtbox.owner_entity = self
	_hurtbox.collision_layer = 64
	_hurtbox.collision_mask = 0
	_hurtbox.add_child(_make_shape(Vector3(1.9, 2.0, 1.4)))
	_hurtbox.hit_received.connect(_on_hit)
	add_child(_hurtbox)
	_build()


## The zone is beaten: from now on it can be broken, and it says so.
func open_up() -> void:
	is_guarded = false
	_sign.visible = not is_broken


func _on_hit(hit: HitData) -> void:
	if is_broken or hit == null or not hit.source is PlayerBase:
		return
	_shake()
	if is_guarded:
		_play(SFX_RING, 1.4)
		FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3.UP * 2.4, "CLEAR ROBOTS FIRST", COLOR_LIVE, 0.9)
		return
	_hits_left -= 1
	SharedFx.burst(get_parent(), global_position + Vector3(0.0, 1.2, 0.5), SharedFx.SPARK, Color("#FFD9A0"), 10, 7.0, 0.35, 0.24, 9.0)
	_play(SFX_RING if _hits_left > 0 else SFX_BREAK, 1.0)
	if _hits_left <= 0:
		smash()


func smash() -> void:
	if is_broken:
		return
	is_broken = true
	_sign.visible = false
	_hurtbox.set_active.call_deferred(false)
	for tube in _tubes:
		tube.visible = false
	_lamp.light_color = COLOR_DEAD
	_lamp.light_energy = 0.7
	var host := get_parent()
	var at := global_position + Vector3(0.0, 1.2, 0.4)
	SharedFx.burst(host, at, SharedFx.SHARD, Color("#FFE2B0"), 16, 6.5, 0.6, 0.22, 14.0)
	SharedFx.burst(host, at, SharedFx.SPARK, COLOR_LIVE, 20, 9.0, 0.6, 0.28, 9.0)
	SharedFx.burst(host, at, SharedFx.PUFF, Color(0.12, 0.11, 0.1, 0.8), 6, 1.8, 1.0, 0.8, -1.0)
	SharedFx.shockwave(host, global_position + Vector3.UP * 0.07, 3.0, COLOR_LIVE, 0.4)
	get_tree().call_group(&"main_camera", &"add_trauma", 0.3)
	broken.emit(self)


func _make_shape(size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	return shape


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var case := StandardMaterial3D.new()
	case.albedo_color = COLOR_CASE
	case.metallic = 0.3
	case.roughness = 0.65
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#23241F")
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color("#B8713A")
	copper.metallic = 0.5
	copper.roughness = 0.45
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = COLOR_LIVE.lightened(0.25)
	_add_box(case, Vector3(1.5, 0.3, 0.8), Vector3(0.0, 0.15, 0.0))
	_add_box(case, Vector3(1.4, 1.7, 0.3), Vector3(0.0, 1.15, -0.2))
	_add_box(dark, Vector3(1.16, 1.3, 0.06), Vector3(0.0, 1.2, -0.03))
	_add_box(case, Vector3(1.6, 0.16, 0.6), Vector3(0.0, 2.04, -0.08))
	for x: float in [-0.34, 0.0, 0.34]:
		for y: float in [0.72, 1.68]:
			_add_cylinder(copper, 0.13, 0.14, Vector3(x, y, 0.1))
		_tubes.append(_add_cylinder(glow, 0.085, 0.84, Vector3(x, 1.2, 0.1)))
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0.0, 1.5, 0.9)
	_lamp.light_color = COLOR_LIVE
	_lamp.light_energy = 1.8
	_lamp.omni_range = 5.0
	add_child(_lamp)
	_sign = WorldSign3D.make_label("BREAK THE FUSE", COLOR_LIVE)
	_sign.font_size = 52
	_sign.position.y = 2.7
	_sign.visible = false
	add_child(_sign)


func _add_box(material: Material, size: Vector3, at: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add_part(mesh, material, at)


func _add_cylinder(material: Material, radius: float, height: float, at: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return _add_part(mesh, material, at)


func _add_part(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	_model.add_child(part)
	return part


func _shake() -> void:
	var shake := create_tween()
	for x: float in [0.08, -0.06, 0.04, 0.0]:
		shake.tween_property(_model, ^"position:x", x, 0.035)


func _play(stream: AudioStream, pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.pitch_scale = pitch
	sound.bus = &"Impacts"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
