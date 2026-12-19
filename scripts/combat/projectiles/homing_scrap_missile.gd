class_name HomingScrapMissile
extends Node3D
## Homing scrap-missile fired in a 4-round barrage by B1: The Harvester.
## Steers toward the player and detonates cleanly on arena pillars/walls (World layer 1),
## player Hurtbox3D, or lifetime expiry.

signal detonated(position: Vector3, hit_player: bool)

@onready var hitbox: Hitbox3D = $Hitbox3D
@onready var wall_detector: Area3D = $WallDetector

var _target: Node3D = null
var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 8.5
var _turn_rate: float = 2.4
var _lifetime: float = 4.0
var _elapsed: float = 0.0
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
	_speed = maxf(p_speed, 1.0)
	_turn_rate = maxf(p_turn_rate, 0.1)
	_lifetime = maxf(p_lifetime, 0.2)
	_elapsed = 0.0
	_active = true

	rotation.y = atan2(-_direction.x, -_direction.z)
	if hitbox != null:
		hitbox.owner_entity = p_owner
		hitbox.activate(p_hit_data)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	if _target != null and is_instance_valid(_target):
		var to_target := _target.global_position - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			var desired := to_target.normalized()
			var current_yaw := atan2(-_direction.x, -_direction.z)
			var target_yaw := atan2(-desired.x, -desired.z)
			var next_yaw := lerp_angle(current_yaw, target_yaw, clampf(_turn_rate * delta, 0.0, 1.0))
			_direction = Vector3(-sin(next_yaw), 0.0, -cos(next_yaw)).normalized()
			rotation.y = next_yaw

	global_position += _direction * _speed * delta
	_elapsed += delta
	if _elapsed >= _lifetime:
		_detonate(false)


func _on_hit_landed(_hurtbox: Hurtbox3D, _hit_data: HitData) -> void:
	_detonate(true)


func _on_wall_body_entered(_body: Node3D) -> void:
	_detonate(false)


func _detonate(hit_player: bool) -> void:
	if not _active:
		return
	_active = false
	if hitbox != null:
		hitbox.deactivate()
	detonated.emit(global_position, hit_player)
	queue_free()
