class_name Hurtbox3D
extends Area3D
## Receives incoming HitData from overlapping Hitbox3D areas.
## Supports invulnerability and frontal deflection (for armored enemies).

signal hit_received(hit_data: HitData)
signal hit_deflected(hit_data: HitData)
## A hit that connected during invulnerability frames (used for perfect-dodge rewards).
signal hit_evaded(hit_data: HitData)

@export var owner_entity: Node
@export var invulnerable: bool = false
## God Mode of the test arena. Apart from `invulnerable`, which every dash switches on and off again.
var ignores_hits: bool = false
@export var deflects_light_frontal: bool = false
@export_range(0.0, 1.0, 0.05) var frontal_deflect_dot_threshold: float = 0.25


func _ready() -> void:
	if owner_entity == null:
		owner_entity = get_parent()


func set_active(enabled: bool) -> void:
	set_deferred(&"monitorable", enabled)
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred(&"disabled", not enabled)


func receive_hit(hit_data: HitData) -> bool:
	if hit_data == null or not monitorable or ignores_hits:
		return false
	if invulnerable:
		hit_evaded.emit(hit_data)
		return false

	if deflects_light_frontal and not hit_data.is_heavy() and _is_frontal_hit(hit_data):
		hit_deflected.emit(hit_data)
		return false

	hit_received.emit(hit_data)
	return true


func _is_frontal_hit(hit_data: HitData) -> bool:
	if not (owner_entity is Node3D):
		return false
	var entity_3d := owner_entity as Node3D
	var forward := -entity_3d.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return false
	forward = forward.normalized()

	var incoming := -hit_data.knockback_direction
	incoming.y = 0.0
	if incoming.length_squared() < 0.0001:
		return true
	incoming = incoming.normalized()

	return forward.dot(incoming) >= frontal_deflect_dot_threshold
