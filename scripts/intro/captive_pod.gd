class_name CaptivePod
extends StaticBody3D
## The glass the machines keep a strong plant asleep in, to drink its sap. Once unlocked, a few punches break it.

signal cracked(hits_left: int)
signal broken

const STALKER := preload("res://assets/player/stalker/P3_TheBambooStalker.glb")
const MODEL_SCALE := 1.02
const FLOOR_HEIGHT := 0.45
const HITS := 3
const SFX_GLASS := preload("res://assets/audio/shared/shared_glass_shatter.wav")
const SFX_KNOCK := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const COLOR_SAP := Color("#FFC04D")
const COLOR_OPEN := Color("#7CF5D0")
const COLOR_LOCKED := Color("#FF2A5F")

## Without one it is an old pod, dark and already empty.
@export var captive: bool = true

@onready var _model: Node3D = $Model
@onready var _hurtbox: Hurtbox3D = $Hurtbox3D
@onready var _light: OmniLight3D = $Light

var is_locked: bool = true
var is_broken: bool = false
var plant: Node3D = null
var _anim: AnimationPlayer = null
var _hits: int = 0
var _time: float = 0.0
var _flash: float = 0.0
var _lamp := StandardMaterial3D.new()
var _sap := StandardMaterial3D.new()


func _ready() -> void:
	for material: StandardMaterial3D in [_lamp, _sap]:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part("Lamp").material_override = _lamp
	_part("Glow").material_override = _sap
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part("Cracks").material_override = white
	_part("Cracks").visible = false
	_hurtbox.owner_entity = self
	_hurtbox.hit_received.connect(_on_hit)
	if captive:
		_seat_the_plant()
	else:
		_part("Glass").visible = false
		_hurtbox.set_active(false)
		_light.visible = false
		_lamp.albedo_color = Color(0.10, 0.10, 0.11)
		_sap.albedo_color = Color(0.13, 0.10, 0.05)
		set_process(false)


func unlock() -> void:
	is_locked = false
	_flash = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flash = move_toward(_flash, 0.0, delta * 2.5)
	var beat := pow(0.5 + 0.5 * sin(_time * (2.2 if is_locked else 5.0)), 2.0)
	_lamp.albedo_color = (COLOR_LOCKED if is_locked else COLOR_OPEN) * (0.45 + 0.55 * beat)
	# The pump: sap leaves the plant in slow pulses. Unlocked, it has stopped.
	_sap.albedo_color = COLOR_SAP * (0.55 + 0.45 * (beat if is_locked else 0.3) + _flash)
	_light.light_energy = 3.4 if is_broken else 2.0 + (1.0 * beat if is_locked else 1.6) + _flash * 3.0
	if not is_locked and not is_broken:
		_light.light_color = COLOR_SAP.lerp(COLOR_OPEN, 0.45)


func _on_hit(hit: HitData) -> void:
	if is_broken or hit == null or not hit.source is PlayerTank:
		return
	_flash = 1.0
	_shake()
	if is_locked:
		_play(SFX_KNOCK, -8.0, 1.5)
		return
	_hits += 1
	_part("Cracks").visible = true
	_play(SFX_GLASS, -9.0 + 2.0 * _hits, 1.7 - 0.15 * _hits)
	var towards: Vector3 = (hit.source as Node3D).global_position - global_position
	towards.y = 0.0
	var at := global_position + towards.normalized() * 1.0 + Vector3.UP * 1.3
	CentipedeFx.burst(get_parent(), at, CentipedeFx.SHARD, Color("#D8FFF0"), 9, 4.5, 0.55, 0.18, 13.0, towards.normalized() + Vector3.UP * 0.4, 50.0)
	cracked.emit(HITS - _hits)
	if _hits >= HITS:
		_break()


func _break() -> void:
	is_broken = true
	_hurtbox.set_active(false)
	_part("Glass").visible = false
	_part("Cracks").visible = false
	_play(SFX_GLASS, 2.0, 0.8)
	_light.light_color = Color("#FFE2B0")
	_light.position = Vector3(1.1, 2.0, 2.0)
	var host := get_parent()
	var at := global_position + Vector3(0.0, 1.5, 0.7)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, Color("#D8FFF0"), 34, 8.0, 0.9, 0.26, 13.0, Vector3(0.0, 0.3, 1.0), 70.0)
	CentipedeFx.burst(host, at, CentipedeFx.DROP, COLOR_SAP, 20, 5.0, 0.7, 0.24, 12.0, Vector3(0.0, 0.4, 1.0), 60.0)
	CentipedeFx.shockwave(host, global_position + Vector3(0.0, 0.07, 1.2), 3.2, COLOR_SAP, 0.45, 0.14)
	broken.emit()


## Asleep on its feet, head down, hanging in the needles. The spear is what the machines took first.
func _seat_the_plant() -> void:
	plant = STALKER.instantiate() as Node3D
	add_child(plant)
	plant.position.y = FLOOR_HEIGHT
	plant.scale = Vector3.ONE * MODEL_SCALE
	(plant.find_child("Bamboo_Spear", true, false) as Node3D).visible = false
	_eyes(false)
	_anim = plant.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.play(&"Stalker_Rebirth_Rise")
	_anim.seek(0.62, true)
	_anim.pause()


## Opens its eyes and stands up.
func wake() -> void:
	_eyes(true)
	_anim.play(&"Stalker_Rebirth_Rise", -1.0, 0.55)
	_anim.seek(0.62, true)
	StalkerFx.leaves(get_parent(), global_position + Vector3.UP * 1.6, 8, 1.6, Vector3.UP, 120.0, 1.4)
	await _anim.animation_finished
	_anim.get_animation(&"Stalker_Idle_Hub").loop_mode = Animation.LOOP_LINEAR
	_anim.play(&"Stalker_Idle_Hub", 0.5)


## Where the seed leaves the body.
func heart() -> Vector3:
	return global_position + Vector3.UP * (FLOOR_HEIGHT + 1.25)


## The body comes apart into leaves.
func let_go() -> void:
	var host := get_parent()
	for i in 4:
		StalkerFx.leaves(host, global_position + Vector3.UP * (0.8 + 0.5 * i), 12, 2.6, Vector3.UP, 110.0, 1.6)
	CentipedeFx.burst(host, heart(), CentipedeFx.GLOW, COLOR_SAP, 22, 2.2, 1.3, 0.3, -1.0)
	CentipedeFx.column(host, global_position + Vector3.UP * FLOOR_HEIGHT, 0.12, 0.7, 2.6, COLOR_SAP, 0.0, 0.4)
	var tw := create_tween()
	tw.tween_property(plant, ^"scale", Vector3(0.1, MODEL_SCALE * 1.15, 0.1), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(plant.hide)


func _eyes(on: bool) -> void:
	for part: String in ["Bamboo_Eyes", "Bamboo_Glow"]:
		(plant.find_child(part, true, false) as Node3D).visible = on


func _part(part: String) -> MeshInstance3D:
	return _model.find_child(part, true, false) as MeshInstance3D


func _shake() -> void:
	var tw := create_tween()
	for x: float in [0.05, -0.04, 0.025, 0.0]:
		tw.tween_property(_model, ^"position:x", x, 0.04)


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	sound.bus = &"Impacts"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
