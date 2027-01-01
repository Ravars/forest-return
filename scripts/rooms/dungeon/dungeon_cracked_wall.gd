class_name DungeonCrackedWall
extends StaticBody3D
## A weak wall with a find behind it. Only the Tank's fully charged heavy brings it down, like the blast bulkheads.

signal shattered(by: PlayerBase)

const MODEL := preload("res://assets/environment/floor1/kit/F1H_Cover_ScrapBarricade_3m.glb")
const SFX_RING := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const COLOR := Color("#FF8A3D")
const HEIGHT := 3.2

## Scrap that lies behind it.
@export var scrap: int = 25

var is_shattered: bool = false

var _model: Node3D = null
var _hurtbox: Hurtbox3D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_child(_make_shape(Vector3(4.0, HEIGHT, 0.9)))
	_hurtbox = Hurtbox3D.new()
	_hurtbox.owner_entity = self
	_hurtbox.collision_layer = 64
	_hurtbox.collision_mask = 0
	_hurtbox.add_child(_make_shape(Vector3(3.0, 2.0, 1.7)))
	_hurtbox.hit_received.connect(_on_hit)
	add_child(_hurtbox)
	_model = Node3D.new()
	add_child(_model)
	# Two rows, so nobody looks over it by chance: the glow through the gaps is the hint.
	for y: float in [0.0, 1.45]:
		var row := MODEL.instantiate() as Node3D
		row.position.y = y
		row.rotation.y = PI if y > 0.0 else 0.0
		_model.add_child(row)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0.0, 1.4, 1.0)
	glow.light_color = COLOR
	glow.light_energy = 1.4
	glow.omni_range = 4.0
	_model.add_child(glow)


func _on_hit(hit: HitData) -> void:
	if is_shattered or hit == null or not hit.source is PlayerBase:
		return
	var player := hit.source as PlayerBase
	var is_tank := player.stats.form_id == PlayerForms.TANK
	if is_tank and hit.is_fully_charged:
		shatter(player)
		return
	_play(1.2)
	var shake := create_tween()
	for x: float in [0.07, -0.06, 0.04, 0.0]:
		shake.tween_property(_model, ^"position:x", x, 0.03)
	SharedFx.burst(get_parent(), global_position + Vector3(0.0, 1.1, 0.7), SharedFx.SPARK, Color("#FFD071"), 8, 5.2, 0.35, 0.16, 10.0)
	FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3(0.0, 2.2, 0.6), "CHARGE HEAVY BLOW" if is_tank else "TOO THICK: THE TANK CAN BREAK IT", COLOR, 0.95)


func shatter(by: PlayerBase = null) -> void:
	if is_shattered:
		return
	is_shattered = true
	_hurtbox.set_active.call_deferred(false)
	set_deferred(&"collision_layer", 0)
	_model.visible = false
	_play(0.7)
	var host := get_parent()
	var at := global_position + Vector3.UP * 1.2
	SharedFx.burst(host, at, SharedFx.SHARD, Color("#D8A86E"), 26, 7.5, 0.8, 0.3, 14.0)
	SharedFx.burst(host, at, SharedFx.SPARK, COLOR, 14, 6.2, 0.45, 0.2, 9.0)
	SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 1.8, Color(0.55, 0.48, 0.40, 0.7), 14, 2.6)
	get_tree().call_group(&"main_camera", &"add_trauma", 0.45)
	PickupDrop.spawn(host, global_position + Vector3.FORWARD * 2.0, RunPowers.find_scrap(scrap))
	shattered.emit(by)


func _make_shape(size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	return shape


func _play(pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX_RING
	sound.pitch_scale = pitch
	sound.bus = &"Impacts"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
