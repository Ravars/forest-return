class_name CrusherPit
extends Node3D
## Crusher pit: enemies walk around it, but one that is knocked in is destroyed.
## Players can dash across; walking in costs health and throws them back out.

signal enemy_crushed(enemy: EnemyBase)

const SAFE_PLAYER_STATES: Array[StringName] = [&"Dash_RootStep", &"Heavy_ReleaseSlam", &"Rebirth_Rise", &"Death_Collapse"]
const RIM_SLIDE_SPEED := 3.5
const SFX_CRUSH := preload("res://assets/audio/enemies_f1/compactor/compactor_bite_impact.wav")

@export var half_size: float = 1.5
@export var player_damage: float = 14.0
## Bosses and heavy machines only take this; anything lighter is destroyed.
@export var heavy_damage: float = 60.0
@export var heavy_health: float = 160.0
@export var roller_speed: float = 1.6

@onready var _left: Node3D = $Rollers.find_child("Roller_L", true, false)
@onready var _right: Node3D = $Rollers.find_child("Roller_R", true, false)

var is_shut: bool = false
var _player_grace: Dictionary = {}
var _boost: float = 0.0
var _swallowed: Array[EnemyBase] = []


func _ready() -> void:
	add_to_group(RoomTraps.GROUP)
	_left.position = Vector3(-0.74, -0.86, 0.0)
	_right.position = Vector3(0.74, -0.86, 0.0)


func _process(delta: float) -> void:
	_boost = move_toward(_boost, 0.0, delta * 5.0)
	if is_shut:
		roller_speed = move_toward(roller_speed, 0.0, delta * 2.0)
	var turn := (roller_speed + _boost) * delta
	_left.rotate_z(-turn)
	_right.rotate_z(turn)


func _physics_process(delta: float) -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy != null and enemy.is_physics_processing() and not enemy.health.is_dead:
			_check_enemy(enemy, delta)
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is PlayerBase:
			_check_player(node as PlayerBase, delta)


## The rollers run down and two plates slide shut under the rim, so the pit can be walked over.
func shut_down() -> void:
	if is_shut:
		return
	is_shut = true
	set_physics_process(false)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#4A4C50")
	steel.metallic = 0.5
	steel.roughness = 0.55
	var lamp := StandardMaterial3D.new()
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.albedo_color = RoomTraps.COLOR_SAFE
	for side: float in [-1.0, 1.0]:
		var plate := _box(Vector3(half_size, 0.08, half_size * 2.0), steel)
		plate.name = "SafePlate_%s" % ("L" if side < 0.0 else "R")
		var strip := _box(Vector3(0.16, 0.02, half_size * 1.8), lamp)
		strip.position = Vector3(-side * (half_size * 0.5 - 0.16), 0.045, 0.0)
		plate.add_child(strip)
		plate.position = Vector3(side * half_size * 1.5, -0.07, 0.0)
		add_child(plate)
		create_tween().tween_property(plate, ^"position:x", side * half_size * 0.5, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	RoomTraps.mark_safe(self, half_size * 1.42)
	_play_crush()


func _box(size: Vector3, material: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	made.mesh = mesh
	return made


func _check_enemy(enemy: EnemyBase, delta: float) -> void:
	var local := to_local(enemy.global_position)
	if enemy.is_out_of_control:
		if _depth(local, 0.0) > 0.25 and not enemy in _swallowed:
			_crush(enemy)
		return
	if enemy.is_player_body_passthrough_active() or local.y > 1.2:
		return # Leaping or rolling over the top.
	if enemy.movement.is_being_knocked_back():
		if _depth(local, 0.0) > 0.25 and not enemy in _swallowed:
			_crush(enemy)
		return
	var depth := _depth(local, 0.45)
	if depth > 0.0:
		enemy.global_position += _way_out(local) * minf(depth, 9.0 * delta)
		_slide_along_rim(enemy, local, delta)


## An enemy heading straight across would stand at the rim forever: carry it round the corner.
func _slide_along_rim(enemy: EnemyBase, local: Vector3, delta: float) -> void:
	var walk := Vector3(enemy.velocity.x, 0.0, enemy.velocity.z)
	if walk.length() < 0.5:
		return
	var along := _way_out(local).cross(Vector3.UP)
	var side := walk.normalized().dot(along)
	if absf(side) < 0.35:
		side = (enemy.global_position - global_position).dot(along)
	enemy.global_position += along * (1.0 if side >= 0.0 else -1.0) * RIM_SLIDE_SPEED * delta


func _crush(enemy: EnemyBase) -> void:
	_swallowed.append(enemy)
	_boost = 14.0
	var heavy := enemy.health.max_health >= heavy_health
	var hit := HitData.create(heavy_damage if heavy else enemy.health.max_health * 3.0, HitData.HitStrength.HEAVY, 6.0, _way_out(to_local(enemy.global_position)), null, 80.0, true)
	hit.hit_position = enemy.global_position
	enemy.hurtbox.invulnerable = false
	enemy.hurtbox.deflects_light_frontal = false
	enemy.hurtbox.receive_hit(hit)
	var at := global_position + Vector3.UP * 0.1
	SharedFx.burst(get_parent(), at, SharedFx.SPARK, Color("#FFD9A0"), 18, 9.0, 0.45, 0.34, 9.0)
	SharedFx.burst(get_parent(), at, SharedFx.SHARD, Color("#8A6A50"), 16, 7.0, 0.8, 0.32, 15.0)
	SharedFx.burst(get_parent(), at, SharedFx.PUFF, Color(0.12, 0.11, 0.10, 0.85), 8, 2.4, 0.9, 1.0, -0.8)
	_play_crush()
	if heavy:
		enemy.movement.apply_impulse(_way_out(to_local(enemy.global_position)) * 9.0, 6.0, 9.0)
		var release_tw := create_tween()
		release_tw.tween_interval(1.0)
		release_tw.tween_callback(func() -> void: _swallowed.erase(enemy))
	else:
		FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3.UP * 1.8, "CRUSHED", Color("#FFD36B"), 1.15)
		create_tween().tween_property(enemy, ^"global_position:y", global_position.y - 2.2, 0.5).set_ease(Tween.EASE_IN)
	enemy_crushed.emit(enemy)


func _check_player(player: PlayerBase, delta: float) -> void:
	var grace: float = maxf(float(_player_grace.get(player, 0.0)) - delta, 0.0)
	_player_grace[player] = grace
	var local := to_local(player.global_position)
	if grace > 0.0 or player.health.is_dead or local.y > 1.0 or _depth(local, -0.15) <= 0.0:
		return
	if player.state_machine.get_current_state_name() in SAFE_PLAYER_STATES:
		return
	_player_grace[player] = 0.9
	_boost = 10.0
	var out := _way_out(local)
	var hit := HitData.create(player_damage, HitData.HitStrength.MID, 0.0, out, null, 0.0, false)
	hit.hit_position = player.global_position
	player.hurtbox.receive_hit(hit)
	player.movement.apply_impulse(out * 12.0, 5.0, 16.0)
	SharedFx.burst(get_parent(), player.global_position, SharedFx.SPARK, Color("#FFD9A0"), 12, 7.0, 0.4, 0.3, 9.0)
	_play_crush()


## How far inside the square opening a point is (negative = outside).
func _depth(local: Vector3, margin: float) -> float:
	return half_size + margin - maxf(absf(local.x), absf(local.z))


func _way_out(local: Vector3) -> Vector3:
	var out := Vector3(signf(local.x), 0.0, 0.0) if absf(local.x) > absf(local.z) else Vector3(0.0, 0.0, signf(local.z))
	return global_transform.basis * (out if out != Vector3.ZERO else Vector3.BACK)


func _play_crush() -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = SFX_CRUSH
	player.pitch_scale = 0.75
	player.bus = &"Impacts"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
