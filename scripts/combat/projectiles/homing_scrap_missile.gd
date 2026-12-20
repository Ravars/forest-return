class_name HomingScrapMissile
extends Node3D
## Homing scrap-missile fired in a 4-round barrage by B1: The Harvester.
## Smoothly descends from the Harvester's shoulder pod to player chest height (y ≈ 0.95m),
## steers toward the player with smoke puffs, and detonates with a fiery burst on player
## Hurtbox3D impact, arena walls/pillars (World layer 1), or lifetime expiry.

signal detonated(position: Vector3, hit_player: bool)

const COLOR_BLAST_ORANGE := Color(1.0, 0.301961, 0.0, 0.92)
const COLOR_BLAST_CORE := Color(1.0, 0.941176, 0.541176, 0.95)
const COLOR_SMOKE := Color(0.14, 0.13, 0.12, 0.55)

@export var target_cruise_height: float = 0.95
@export var vertical_homing_speed: float = 7.5
@export var proximity_hit_radius: float = 0.85

@onready var hitbox: Hitbox3D = $Hitbox3D
@onready var wall_detector: Area3D = $WallDetector

var _target: Node3D = null
var _owner_entity: Node = null
var _hit_data: HitData = null
var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 8.5
var _turn_rate: float = 2.4
var _lifetime: float = 4.0
var _elapsed: float = 0.0
var _smoke_timer: float = 0.0
var _active: bool = false


func _ready() -> void:
	if hitbox != null and not hitbox.hit_landed.is_connected(_on_hit_landed):
		hitbox.hit_landed.connect(_on_hit_landed)
	if wall_detector != null and not wall_detector.body_entered.is_connected(_on_wall_body_entered):
		wall_detector.body_entered.connect(_on_wall_body_entered)


func launch(
	p_origin: Vector3,
	p_initial_dir: Vector3,
	p_target: Node3D,
	p_speed: float,
	p_turn_rate: float,
	p_lifetime: float,
	p_hit_data: HitData,
	p_owner: Node
) -> void:
	global_position = p_origin
	var flat := Vector3(p_initial_dir.x, 0.0, p_initial_dir.z)
	_direction = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	_target = p_target
	_owner_entity = p_owner
	_hit_data = p_hit_data
	_speed = maxf(p_speed, 1.0)
	_turn_rate = maxf(p_turn_rate, 0.1)
	_lifetime = maxf(p_lifetime, 0.2)
	_elapsed = 0.0
	_smoke_timer = 0.0
	_active = true

	rotation.y = atan2(-_direction.x, -_direction.z)
	if hitbox != null:
		hitbox.owner_entity = p_owner
		hitbox.activate(p_hit_data)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	var desired_y := target_cruise_height
	if _target != null and is_instance_valid(_target):
		desired_y = _target.global_position.y + target_cruise_height
		var to_target := _target.global_position - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			var desired := to_target.normalized()
			var current_yaw := atan2(-_direction.x, -_direction.z)
			var target_yaw := atan2(-desired.x, -desired.z)
			var next_yaw := lerp_angle(current_yaw, target_yaw, clampf(_turn_rate * delta, 0.0, 1.0))
			_direction = Vector3(-sin(next_yaw), 0.0, -cos(next_yaw)).normalized()
			rotation.y = next_yaw

	# Descend smoothly from shoulder pod height (y ≈ 2.35m) to player chest height (y ≈ 0.95m)
	var next_y := move_toward(global_position.y, desired_y, vertical_homing_speed * delta)
	var dy := next_y - global_position.y
	global_position = Vector3(
		global_position.x + _direction.x * _speed * delta,
		next_y,
		global_position.z + _direction.z * _speed * delta
	)
	rotation.x = clampf(atan2(dy, maxf(_speed * delta, 0.001)), -0.5, 0.5)

	# Smoke ribbon puff trail
	_smoke_timer += delta
	if _smoke_timer >= 0.08:
		_smoke_timer = 0.0
		_spawn_smoke_puff()

	# Guaranteed proximity hit check against player Hurtbox3D (handles fast movement & first-frame spawns)
	if _check_direct_target_hit():
		return

	_elapsed += delta
	if _elapsed >= _lifetime:
		_detonate(false)


func _check_direct_target_hit() -> bool:
	if _target == null or not is_instance_valid(_target) or _hit_data == null:
		return false
	var hurtbox := _target.get_node_or_null("Hurtbox3D") as Hurtbox3D
	if hurtbox == null or hurtbox.invulnerable:
		return false
	var diff := hurtbox.global_position - global_position
	var horiz_dist := Vector2(diff.x, diff.z).length()
	if horiz_dist <= proximity_hit_radius and absf(diff.y) <= 1.05:
		var delivered := _hit_data.duplicate_for_delivery(_direction, _owner_entity, hurtbox.global_position)
		if hurtbox.receive_hit(delivered):
			_detonate(true)
			return true
	return false


func _on_hit_landed(_hurtbox: Hurtbox3D, _hit_data_delivered: HitData) -> void:
	_detonate(true)


func _on_wall_body_entered(_body: Node3D) -> void:
	_detonate(false)


func _detonate(hit_player: bool) -> void:
	if not _active:
		return
	_active = false
	if hitbox != null:
		hitbox.deactivate()
	_spawn_explosion_vfx()
	detonated.emit(global_position, hit_player)
	queue_free()


func _spawn_smoke_puff() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var puff := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.28
	sphere.radial_segments = 8
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_SMOKE
	sphere.material = mat
	puff.mesh = sphere
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(puff)
	puff.global_position = global_position - _direction * 0.35

	var tw := parent_node.create_tween().set_parallel(true)
	tw.tween_property(puff, "scale", Vector3(2.2, 2.2, 2.2), 0.32)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.32)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(puff):
			puff.queue_free()
	)


func _spawn_explosion_vfx() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var blast := Node3D.new()
	blast.name = "MissileExplosionVFX"
	parent_node.add_child(blast)
	blast.global_position = global_position

	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.albedo_color = COLOR_BLAST_ORANGE
	var outer := MeshInstance3D.new()
	var outer_sphere := SphereMesh.new()
	outer_sphere.radius = 0.45
	outer_sphere.height = 0.9
	outer_sphere.radial_segments = 12
	outer_sphere.rings = 6
	outer_sphere.material = outer_mat
	outer.mesh = outer_sphere
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blast.add_child(outer)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.albedo_color = COLOR_BLAST_CORE
	var core := MeshInstance3D.new()
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 0.28
	core_sphere.height = 0.56
	core_sphere.radial_segments = 10
	core_sphere.rings = 5
	core_sphere.material = core_mat
	core.mesh = core_sphere
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blast.add_child(core)

	var tw := parent_node.create_tween().set_parallel(true)
	tw.tween_property(outer, "scale", Vector3(2.8, 2.8, 2.8), 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(outer_mat, "albedo_color:a", 0.0, 0.24)
	tw.tween_property(core, "scale", Vector3(2.0, 2.0, 2.0), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(blast):
			blast.queue_free()
	)
