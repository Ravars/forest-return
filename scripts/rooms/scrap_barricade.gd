class_name ScrapBarricade
extends StaticBody3D
## Three-hit scrap barricade sealing the north alcove of the Rat Pup rescue room.
## Stays locked while Floor 1 enemies remain; once unlocked, shatters on the 3rd player punch.

signal hit_taken(hits_left: int)
signal broken

const HITS := 3
const SFX_HIT := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const SFX_SHATTER := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const SFX_LOCKED := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const COLOR_LOCKED_TEXT := Color("#FF9E2C")
const COLOR_SCRAP := Color("#D8A86E")
const COLOR_SPARK := Color("#FFD071")

@export var hits_required: int = HITS
@export var heavy_hits_one_shot: bool = false

@onready var _model: Node3D = $Model
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _hurtbox: Hurtbox3D = $Hurtbox3D

var is_locked: bool = true
var is_broken: bool = false
var hits_taken: int = 0


func _ready() -> void:
	if _hurtbox != null:
		_hurtbox.owner_entity = self
		if not _hurtbox.hit_received.is_connected(_on_hit):
			_hurtbox.hit_received.connect(_on_hit)


func unlock() -> void:
	is_locked = false


func _on_hit(hit: HitData) -> void:
	if is_broken or hit == null or not (hit.source is PlayerBase):
		return
	_shake()
	var host := get_parent() if get_parent() != null else self
	if is_locked:
		_play(SFX_LOCKED, -8.0, 1.45)
		if host.is_inside_tree():
			FloatingDamageNumber3D.spawn_text(host, global_position + Vector3.UP * 1.8, "CLEAR ENEMIES FIRST", COLOR_LOCKED_TEXT, 0.9)
		return

	if heavy_hits_one_shot and hit.is_heavy():
		hits_taken = hits_required
	else:
		hits_taken += 1
	_play(SFX_HIT, -6.0 + 1.5 * mini(hits_taken, hits_required), 1.15 - 0.1 * mini(hits_taken, hits_required))

	var towards := Vector3.BACK
	if hit.source is Node3D:
		var delta := (hit.source as Node3D).global_position - global_position
		delta.y = 0.0
		if delta.length_squared() > 0.001:
			towards = delta.normalized()
	var at := global_position + towards * 0.65 + Vector3.UP * 1.0
	if host.is_inside_tree():
		SharedFx.burst(host, at, SharedFx.SHARD, COLOR_SCRAP, 10, 4.5, 0.55, 0.20, 13.0, towards + Vector3.UP * 0.45, 55.0)
		SharedFx.burst(host, at, SharedFx.SPARK, COLOR_SPARK, 6, 5.2, 0.35, 0.16, 10.0, towards + Vector3.UP * 0.3, 60.0)

	hit_taken.emit(maxi(hits_required - hits_taken, 0))
	if hits_taken >= hits_required:
		shatter()


func shatter() -> void:
	if is_broken:
		return
	is_broken = true
	if _hurtbox != null:
		_hurtbox.set_active(false)
	if _collision != null:
		_collision.set_deferred(&"disabled", true)
	if _model != null:
		_model.visible = false

	_play(SFX_SHATTER, 0.0, 0.78)
	var host := get_parent() if get_parent() != null else self
	if host.is_inside_tree():
		var at := global_position + Vector3(0.0, 1.0, 0.2)
		SharedFx.burst(host, at, SharedFx.SHARD, COLOR_SCRAP, 26, 6.8, 0.8, 0.24, 14.0, Vector3(0.0, 0.45, 0.85), 75.0)
		SharedFx.burst(host, at, SharedFx.SPARK, COLOR_SPARK, 12, 6.0, 0.45, 0.18, 9.0, Vector3(0.0, 0.5, 0.6), 70.0)
		SharedFx.dust_ring(host, global_position + Vector3(0.0, 0.08, 0.25), 1.6, Color(0.55, 0.48, 0.40, 0.65), 12, 2.4, 0.75, 0.55)
	broken.emit()


func _shake() -> void:
	if _model == null:
		return
	var tw := create_tween()
	for x: float in [0.06, -0.05, 0.03, 0.0]:
		tw.tween_property(_model, ^"position:x", x, 0.035)


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	if not is_inside_tree():
		return
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	sound.bus = &"Impacts" if AudioServer.get_bus_index(&"Impacts") >= 0 else &"Master"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
