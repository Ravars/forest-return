class_name SludgeGlobProjectile
extends Node3D
## Parabolic arcing acid-sludge projectile lobbed by The Mulch-Spitter.
## Delivers splash damage via Hitbox3D on landing and spawns an AcidMossPuddle.

signal impacted(impact_position: Vector3, spawned_puddle: AcidMossPuddle)

@onready var glob_mesh: MeshInstance3D = $GlobMesh
@onready var impact_hitbox: Hitbox3D = $ImpactHitbox3D

var _start_position: Vector3 = Vector3.ZERO
var _target_position: Vector3 = Vector3.ZERO
var _flight_duration: float = 0.6
var _arc_height: float = 3.0
var _elapsed: float = 0.0
var _launched: bool = false
var _impacted: bool = false
var _cleanup_frames: int = 0

var _hit_data: HitData = null
var _puddle_scene: PackedScene = null
var _puddle_radius: float = 2.1
var _puddle_duration: float = 6.0
var _puddle_slow: float = 0.55
var _owner_entity: Node = null


func launch(
	p_start: Vector3,
	p_target: Vector3,
	p_attack: MulchSpitterAttackData,
	p_owner: Node
) -> void:
	_start_position = p_start
	_target_position = p_target
	_owner_entity = p_owner
	_flight_duration = maxf(p_attack.projectile_flight_time, 0.1)
	_arc_height = p_attack.projectile_arc_height
	_puddle_scene = p_attack.puddle_scene
	_puddle_radius = p_attack.puddle_radius
	_puddle_duration = p_attack.puddle_duration
	_puddle_slow = p_attack.puddle_slow_multiplier

	var dir := p_target - p_start
	dir.y = 0.0
	_hit_data = p_attack.build_hit_data(dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD, p_owner)

	global_position = _start_position
	if impact_hitbox != null:
		impact_hitbox.owner_entity = _owner_entity
		impact_hitbox.deactivate()
	_elapsed = 0.0
	_launched = true
	_impacted = false


func _physics_process(delta: float) -> void:
	if not _launched:
		return
	if _impacted:
		_cleanup_frames -= 1
		if _cleanup_frames <= 0:
			if impact_hitbox != null:
				impact_hitbox.deactivate()
			queue_free()
		return

	_elapsed += delta
	var t := clampf(_elapsed / _flight_duration, 0.0, 1.0)
	var pos := _start_position.lerp(_target_position, t)
	# Smooth parabolic arc: 4 * t * (1 - t) peaks at 1.0 when t = 0.5.
	pos.y += 4.0 * _arc_height * t * (1.0 - t)
	global_position = pos

	if t >= 1.0:
		_detonate()


func _detonate() -> void:
	_impacted = true
	_cleanup_frames = 2
	global_position = _target_position
	if glob_mesh != null:
		glob_mesh.visible = false

	# Keep splash Hitbox3D active for 2 physics frames so Jolt detects overlapping Hurtbox3D reliably.
	if impact_hitbox != null and _hit_data != null:
		impact_hitbox.owner_entity = _owner_entity
		impact_hitbox.activate(_hit_data)

	var puddle: AcidMossPuddle = null
	if _puddle_scene != null and get_parent() != null:
		puddle = _puddle_scene.instantiate() as AcidMossPuddle
		if puddle != null:
			puddle.configure(_puddle_radius, _puddle_duration, _puddle_slow)
			get_parent().add_child(puddle)
			puddle.global_position = _target_position

	impacted.emit(_target_position, puddle)
