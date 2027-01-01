class_name SealedCage
extends StaticBody3D
## A plant the robots locked away. It rises from the floor of a cleared room and can be left alone: breaking it
## calls an ambush, and whoever beats that takes the power inside. RoomRunManager places it and runs the ambush.

signal broken(cage: SealedCage)

const HITS := 3
const RADIUS := 1.05
const HEIGHT := 2.1
const BARS := 8
const RISE_TIME := 0.7
const COLOR_BAR := Color("#4A4F48")
const PLANT := preload("res://assets/environment/seed_experiments/SX_GraftRig.glb")
const SFX_RING := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const SFX_BREAK := preload("res://assets/audio/shared/shared_glass_shatter.wav")

## The plant inside: a PowerData family.
var family: StringName = &"thorn"

var _hits_left: int = HITS
var _model: Node3D = null
var _sign: Node3D = null
var _hurtbox: Hurtbox3D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_child(_make_shape(RADIUS))
	_hurtbox = Hurtbox3D.new()
	_hurtbox.owner_entity = self
	_hurtbox.collision_layer = 64
	_hurtbox.collision_mask = 0
	_hurtbox.add_child(_make_shape(RADIUS + 0.15))
	_hurtbox.hit_received.connect(_on_hit)
	add_child(_hurtbox)
	_build_model()
	_build_sign()
	_model.position.y = -HEIGHT - 0.3
	create_tween().tween_property(_model, ^"position:y", 0.0, RISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SharedFx.dust_ring(get_parent(), global_position + Vector3.UP * 0.1, 1.1, Color(0.55, 0.48, 0.40, 0.8), 14, 2.6)


func _on_hit(hit: HitData) -> void:
	# Only players: an enemy's stray swing must not start the ambush.
	if _hits_left <= 0 or hit == null or not hit.source is PlayerBase:
		return
	_hits_left -= 1
	SharedFx.burst(get_parent(), global_position + Vector3.UP * 1.1, SharedFx.SPARK, Color("#FFD9A0"), 9, 7.0, 0.3, 0.24, 9.0)
	_play(SFX_RING if _hits_left > 0 else SFX_BREAK)
	if _hits_left > 0:
		var shake := create_tween()
		for x: float in [0.10, -0.08, 0.05, 0.0]:
			shake.tween_property(_model, ^"position:x", x, 0.035)
		return
	_break()


func _break() -> void:
	_hurtbox.set_active(false)
	set_deferred(&"collision_layer", 0)
	_sign.visible = false
	_model.visible = false
	var host := get_parent()
	var color: Color = RunRewards.INFO[family]["color"]
	SharedFx.burst(host, global_position + Vector3.UP, SharedFx.SHARD, COLOR_BAR, 18, 7.5, 0.7, 0.3, 15.0)
	SharedFx.burst(host, global_position + Vector3.UP, SharedFx.PETAL, color, 16, 4.0, 0.9, 0.24, 1.5)
	SharedFx.shockwave(host, global_position + Vector3.UP * 0.07, 3.2, RoomDanger.COLOR, 0.45)
	# An alarm runs through the floor while the hatches get ready.
	var alarm := create_tween()
	for radius: float in [6.0, 9.0]:
		alarm.tween_interval(0.28)
		alarm.tween_callback(func() -> void: SharedFx.shockwave(host, global_position + Vector3.UP * 0.07, radius, FloorHatch.COLOR_LIGHT, 0.5, 0.12))
	get_tree().call_group(&"main_camera", &"add_trauma", 0.35)
	broken.emit(self)
	SharedFx.free_after(self, 2.0)


func _make_shape(radius: float) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = HEIGHT
	shape.shape = cylinder
	shape.position.y = HEIGHT * 0.5
	return shape


func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var plant := PLANT.instantiate() as Node3D
	_model.add_child(plant)
	for node in plant.find_children("*", "MeshInstance3D", true, false):
		# The pieces it would break into, and the sprout left afterwards.
		if String(node.name).begins_with("Chunk_") or String(node.name).begins_with("Sprout"):
			(node as MeshInstance3D).visible = false
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_BAR
	steel.metallic = 0.3
	steel.roughness = 0.6
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = RoomDanger.COLOR
	for i in BARS:
		var a := TAU * i / BARS
		_add_part(_bar_mesh(), steel, Vector3(cos(a) * RADIUS, HEIGHT * 0.5, sin(a) * RADIUS))
	for y: float in [0.08, HEIGHT]:
		_add_part(_ring_mesh(RADIUS - 0.1, RADIUS + 0.1), steel, Vector3.UP * y)
	_add_part(_ring_mesh(RADIUS + 0.02, RADIUS + 0.12), light, Vector3.UP * HEIGHT * 0.5)


func _bar_mesh() -> CylinderMesh:
	var bar := CylinderMesh.new()
	bar.top_radius = 0.055
	bar.bottom_radius = 0.055
	bar.height = HEIGHT
	bar.radial_segments = 6
	return bar


func _ring_mesh(inner: float, outer: float) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 24
	ring.ring_segments = 6
	return ring


func _add_part(mesh: Mesh, material: Material, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	_model.add_child(part)


func _build_sign() -> void:
	var info: Dictionary = RunRewards.INFO[family]
	_sign = Node3D.new()
	_sign.position.y = HEIGHT + 1.35
	_sign.add_child(WorldSign3D.make_icon(info["icon"], 0.9))
	var title := WorldSign3D.make_label("BREAK IT: A POWER,\nAN AMBUSH, +%d RUST" % RunRust.CAGE, RoomDanger.COLOR)
	title.font_size = 58
	title.position.y = -0.8
	_sign.add_child(title)
	add_child(_sign)


func _play(stream: AudioStream) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.bus = &"Impacts"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
