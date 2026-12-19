class_name ThornSeedProjectile
extends Node3D
## Slow-moving glowing orange-green thorn-seed fired in a 6-spoke radial nova by The Care-Pod.
## Damages overlapping PlayerHurtbox via Hitbox3D and despawns on player hit, wall hit, or expiry.

signal hit_player(hurtbox: Hurtbox3D)
signal expired

@onready var hitbox: Hitbox3D = $Hitbox3D
@onready var wall_detector: Area3D = $WallDetector

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 5.2
var _lifetime: float = 3.5
var _elapsed: float = 0.0
var _active: bool = false


func _ready() -> void:
	if hitbox != null and not hitbox.hit_landed.is_connected(_on_hit_landed):
		hitbox.hit_landed.connect(_on_hit_landed)
	if wall_detector != null and not wall_detector.body_entered.is_connected(_on_wall_body_entered):
		wall_detector.body_entered.connect(_on_wall_body_entered)


func launch(
	p_origin: Vector3,
	p_direction: Vector3,
	p_speed: float,
	p_lifetime: float,
	p_hit_data: HitData,
	p_owner: Node
) -> void:
	global_position = p_origin
	var flat := Vector3(p_direction.x, 0.0, p_direction.z)
	_direction = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	_speed = maxf(p_speed, 0.5)
	_lifetime = maxf(p_lifetime, 0.1)
	_elapsed = 0.0
	_active = true

	rotation.y = atan2(-_direction.x, -_direction.z)
	if hitbox != null:
		hitbox.owner_entity = p_owner
		hitbox.activate(p_hit_data)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	global_position += _direction * _speed * delta
	_elapsed += delta
	if _elapsed >= _lifetime:
		_despawn(false)


func _on_hit_landed(hurtbox: Hurtbox3D, _hit_data: HitData) -> void:
	hit_player.emit(hurtbox)
	_despawn(true)


func _on_wall_body_entered(_body: Node3D) -> void:
	_despawn(false)


func _despawn(was_hit: bool) -> void:
	if not _active:
		return
	_active = false
	if hitbox != null:
		hitbox.deactivate()
	if not was_hit:
		expired.emit()
	queue_free()
