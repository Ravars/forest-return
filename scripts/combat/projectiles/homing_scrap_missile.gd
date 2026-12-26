class_name HomingScrapMissile
extends Node3D
## Homing scrap-missile fired in a 4-round barrage by B1: The Harvester.
## Smoothly descends from the Harvester's shoulder pod to player chest height (y ≈ 0.95m),
## steers toward the player with smoke puffs, and detonates with a fiery burst on player
## Hurtbox3D impact, arena walls/pillars (World layer 1), or lifetime expiry.

signal detonated(position: Vector3, hit_player: bool)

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
var _smoke: CPUParticles3D = null
var _flame: CPUParticles3D = null
var _active: bool = false


func _ready() -> void:
	add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	_build_trail()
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
	_active = true
	_smoke.emitting = true
	_flame.emitting = true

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


func reflect_from_slam(player: Node3D, origin: Vector3) -> bool:
	if hitbox == null or hitbox.owner_entity == player:
		return false
	var shooter := hitbox.owner_entity as Node3D
	var dir := ProjectileReflector.compute_return_direction(self, shooter, origin)
	var hit := hitbox._current_hit_data
	if hit != null:
		hit = hit.duplicate() as HitData
		hit.knockback_direction = dir
	_direction = dir
	_speed *= 1.3
	_owner_entity = player
	_target = shooter
	hitbox.owner_entity = player
	hitbox.collision_mask = ProjectileReflector.ENEMY_HURTBOX_LAYER
	hitbox.activate(hit)
	rotation.y = atan2(-dir.x, -dir.z)
	ProjectileReflector.lift_toward_shooter(self, shooter)
	_elapsed = minf(_elapsed, 0.0) - ProjectileReflector.REFLECTED_LIFETIME_BONUS
	return true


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
	_release_smoke()
	_spawn_explosion_vfx()
	detonated.emit(global_position, hit_player)
	queue_free()


func _build_trail() -> void:
	_smoke = CentipedeFx.make_particles(CentipedeFx.PUFF, HarvesterFx.SMOKE, 22, 0.35, 0.62, 0.42, -0.5)
	_flame = CentipedeFx.make_particles(CentipedeFx.PUFF, HarvesterFx.FIRE, 10, 0.2, 0.14, 0.34, 0.0)
	for trail: CPUParticles3D in [_smoke, _flame]:
		trail.explosiveness = 0.0
		trail.local_coords = false
		trail.position = Vector3(0.0, 0.0, 0.42)
		add_child(trail)


## Leaves the smoke ribbon behind so it fades out instead of vanishing with the missile.
func _release_smoke() -> void:
	if _smoke == null or get_parent() == null:
		return
	_smoke.emitting = false
	_smoke.reparent(get_parent())
	CentipedeFx.free_after(_smoke, _smoke.lifetime)
	_smoke = null


func _spawn_explosion_vfx() -> void:
	if get_parent() != null:
		HarvesterFx.explosion(get_parent(), global_position, 1.0)
