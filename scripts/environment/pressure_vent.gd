class_name PressureVent
extends Node3D
## Floor hatch over a steam shaft. While enemies are about it blows on a timer and hurts whoever
## stands on it (amber warning). Striking it sets it off early: that blast is gold, hits enemies
## harder and spares every player.

signal erupted(by_player: bool)

const GROUP := &"pressure_vent"

enum Phase { IDLE, WARNING, VENTING }

const COLOR_WARNING := Color("#FF7A2A")
const COLOR_PLAYER := Color("#FFD24A")
const COLOR_STEAM := Color(0.86, 0.97, 0.94, 0.75)
const COLOR_REST := Color(0.16, 0.07, 0.03)
const SFX_CLANK := preload("res://assets/audio/shared/shared_armor_deflect.wav")
const SFX_BLAST := preload("res://assets/audio/shared/shared_maul_impact_heavy.wav")

@export var start_delay: float = 3.0
@export var interval: float = 7.0
@export var warning_time: float = 1.1
@export var struck_warning_time: float = 0.55
@export var vent_time: float = 0.7
@export var radius: float = 1.6
@export var player_damage: float = 12.0
@export var enemy_damage: float = 20.0
@export var struck_enemy_damage: float = 34.0
## Seconds after a blast before a player can set it off again.
@export var struck_cooldown: float = 4.0

@onready var _hurtbox: Hurtbox3D = $Hurtbox3D
@onready var _glow: OmniLight3D = $Glow
@onready var _left: Node3D = $Model.find_child("Hatch_L", true, false)
@onready var _right: Node3D = $Model.find_child("Hatch_R", true, false)

var is_shut: bool = false
var phase: Phase = Phase.IDLE
var _by: PlayerBase = null
var _timer: float = 0.0
var _cooldown: float = 0.0
var _marker: MeshInstance3D = null
var _heat := StandardMaterial3D.new()


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(RoomTraps.GROUP)
	_timer = start_delay
	_heat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_heat.albedo_color = COLOR_REST
	($Model.find_child("Heat", true, false) as MeshInstance3D).material_override = _heat
	_hurtbox.owner_entity = self
	_hurtbox.hit_received.connect(_on_struck)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	match phase:
		Phase.IDLE:
			if not _has_living_enemies():
				return
			_timer -= delta
			if _timer <= 0.0:
				_warn(warning_time, null)
		Phase.WARNING:
			_timer -= delta
			var shake := sin(_timer * 70.0) * 0.05
			_open(0.10 + shake)
			if _timer <= 0.0:
				_erupt()
		Phase.VENTING:
			_timer -= delta
			if _timer <= 0.0:
				_settle()


## Shut for good: the hatch closes and its light turns to the safe colour.
func shut_down() -> void:
	if is_shut:
		return
	is_shut = true
	phase = Phase.IDLE
	_by = null
	set_physics_process(false)
	_hurtbox.set_active(false)
	if is_instance_valid(_marker):
		_marker.queue_free()
	_open(0.0)
	_glow.light_color = RoomTraps.COLOR_SAFE
	var tw := create_tween().set_parallel()
	tw.tween_property(_heat, ^"albedo_color", RoomTraps.COLOR_SAFE, 0.5)
	tw.tween_property(_glow, ^"light_energy", 0.7, 0.5)
	SharedFx.dust_ring(self, global_position + Vector3.UP * 0.1, radius * 0.5, COLOR_STEAM, 6, 1.2, 0.7, 0.5)
	RoomTraps.mark_safe(self, radius + 0.1)
	_play(SFX_CLANK, -8.0, 0.6)


## Set it off for a player; ignored while it is already going or cooling down.
func strike(player: PlayerBase) -> bool:
	if is_shut or phase != Phase.IDLE or _cooldown > 0.0 or player == null:
		return false
	_play(SFX_CLANK, -4.0, 0.8)
	_warn(struck_warning_time, player)
	return true


## Set off by a Valve-Monk, hostile, after `time` seconds.
func trigger(time: float) -> bool:
	if is_shut or phase != Phase.IDLE:
		return false
	_warn(time, null)
	return true


## A warning already running becomes the player's, and blows soon.
func turn_over(player: PlayerBase) -> void:
	if phase != Phase.WARNING or _by != null or player == null:
		return
	if is_instance_valid(_marker):
		_marker.queue_free()
	_warn(struck_warning_time, player)


func is_players_blast() -> bool:
	return phase != Phase.IDLE and _by != null


func _on_struck(hit: HitData) -> void:
	strike(hit.source as PlayerBase if is_instance_valid(hit.source) else null)


func _warn(time: float, by: PlayerBase) -> void:
	phase = Phase.WARNING
	_timer = time
	_by = by
	_hurtbox.set_active(false)
	var color := COLOR_PLAYER if by != null else COLOR_WARNING
	_marker = SharedFx.telegraph(self, global_position + Vector3.UP * 0.07, radius, time, color)
	_glow.light_color = color
	var tw := create_tween().set_parallel()
	tw.tween_property(_heat, ^"albedo_color", color, time)
	tw.tween_property(_glow, ^"light_energy", 2.2, time)


func _erupt() -> void:
	phase = Phase.VENTING
	_timer = vent_time
	_open(1.25)
	if is_instance_valid(_marker):
		_marker.queue_free()
	var by := _by if is_instance_valid(_by) else null
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.health.is_dead and _covers(enemy.global_position):
			_hit(enemy.hurtbox, enemy, struck_enemy_damage if _by != null else enemy_damage, HitData.HitStrength.HEAVY, by)
	if _by == null:
		for node in get_tree().get_nodes_in_group(&"player"):
			var player := node as PlayerBase
			if player != null and not player.health.is_dead and _covers(player.global_position):
				_hit(player.hurtbox, player, player_damage, HitData.HitStrength.MID, null)
	var at := global_position + Vector3.UP * 0.15
	var tint := COLOR_PLAYER if _by != null else COLOR_WARNING
	SharedFx.burst(self, at, SharedFx.PUFF, COLOR_STEAM, 22, 8.5, 0.75, 1.5, -1.0, Vector3.UP, 9.0)
	SharedFx.burst(self, at, SharedFx.PUFF, COLOR_STEAM.lerp(tint, 0.35), 12, 4.5, 0.9, 1.3, -1.0, Vector3.UP, 26.0)
	SharedFx.dust_ring(self, at, radius * 0.6, COLOR_STEAM, 10, 3.2, 1.0, 0.7)
	SharedFx.burst(self, at, SharedFx.DROP, tint, 8, 7.0, 0.7, 0.2, 14.0, Vector3.UP, 35.0)
	SharedFx.shockwave(self, global_position + Vector3.UP * 0.07, radius, tint, 0.3, 0.16)
	_play(SFX_BLAST, -3.0, 1.35)
	erupted.emit(_by != null)


func _hit(hurtbox: Hurtbox3D, body: Node3D, damage: float, strength: HitData.HitStrength, by: PlayerBase) -> void:
	var out := body.global_position - global_position
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3.BACK
	var hit := HitData.create(damage, strength, 9.0, out, by, 40.0, false)
	hit.hit_position = body.global_position
	hurtbox.receive_hit(hit)


func _settle() -> void:
	if is_shut:
		return
	phase = Phase.IDLE
	_timer = interval
	_cooldown = struck_cooldown
	_by = null
	var tw := create_tween().set_parallel()
	tw.tween_method(_open, 1.25, 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_heat, ^"albedo_color", COLOR_REST, 0.8)
	tw.tween_property(_glow, ^"light_energy", 0.0, 0.8)
	var rearm_tw := create_tween()
	rearm_tw.tween_interval(struck_cooldown)
	rearm_tw.tween_callback(func() -> void:
		if not is_shut:
			_hurtbox.set_active(true))


## Leaves hinge on their outer edges.
func _open(angle: float) -> void:
	_tilt(_left, 0.98, -angle)
	_tilt(_right, -0.98, angle)


func _tilt(leaf: Node3D, hinge_x: float, angle: float) -> void:
	var basis_ := Basis(Vector3.BACK, angle)
	var hinge := Vector3(-hinge_x, 0.0, 0.0)
	leaf.transform = Transform3D(basis_, hinge - basis_ * hinge)


func _covers(point: Vector3) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length() <= radius


func _has_living_enemies() -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is EnemyBase and not (node as EnemyBase).health.is_dead:
			return true
	return false


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = &"Impacts"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
