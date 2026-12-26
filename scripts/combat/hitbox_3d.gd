class_name Hitbox3D
extends Area3D
## Delivers HitData to overlapping Hurtbox3D targets while active.
## Tracks already-struck hurtboxes per activation window so a single swing hits once.

signal hit_landed(hurtbox: Hurtbox3D, hit_data: HitData)

@export var owner_entity: Node
@export var default_hit_data: HitData

## Called with (hurtbox, hit_data) just before a hit is delivered, so it can differ from target to target.
var adjust_hit: Callable

var _is_active: bool = false
var _current_hit_data: HitData = null
var _already_hit: Array[Hurtbox3D] = []


func _ready() -> void:
	if owner_entity == null:
		owner_entity = get_parent()
	area_entered.connect(_on_area_entered)
	_is_active = false
	monitoring = false
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = true


func activate(hit_data: HitData = null) -> void:
	_already_hit.clear()
	_current_hit_data = hit_data if hit_data != null else default_hit_data
	_is_active = true
	monitoring = true
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = false
	# Immediately check any hurtboxes already overlapping when the hitbox turns on.
	for area in get_overlapping_areas():
		_try_hit_area(area)


func deactivate() -> void:
	_is_active = false
	_already_hit.clear()
	call_deferred(&"_sync_monitoring_state")


func _sync_monitoring_state() -> void:
	monitoring = _is_active
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = not _is_active


func is_active() -> bool:
	return _is_active


func _on_area_entered(area: Area3D) -> void:
	if not _is_active:
		return
	_try_hit_area(area)


func _try_hit_area(area: Area3D) -> void:
	if not (area is Hurtbox3D):
		return
	var hurtbox := area as Hurtbox3D
	# A projectile can outlive the one who threw it.
	if not is_instance_valid(owner_entity):
		owner_entity = null
	elif hurtbox.owner_entity == owner_entity:
		return
	if hurtbox in _already_hit:
		return
	if _current_hit_data == null:
		return

	var direction := _compute_hit_direction(hurtbox)
	var delivered := _current_hit_data.duplicate_for_delivery(
		direction,
		owner_entity,
		hurtbox.global_position
	)
	if adjust_hit.is_valid():
		adjust_hit.call(hurtbox, delivered)
	_already_hit.append(hurtbox)
	if _is_stopped_by_barrier(hurtbox, delivered):
		return
	if hurtbox.receive_hit(delivered):
		hit_landed.emit(hurtbox, delivered)


## Player swings cannot reach through a raised attack barrier (e.g., Aegis-Canister wall).
func _is_stopped_by_barrier(hurtbox: Hurtbox3D, hit_data: HitData) -> bool:
	var attacker := owner_entity as Node3D
	if attacker == null or not attacker.is_in_group(&"player"):
		return false
	return CombatDelivery.is_stopped_by_barrier(get_tree(), attacker, hurtbox, hit_data)


func _compute_hit_direction(hurtbox: Hurtbox3D) -> Vector3:
	if _current_hit_data.knockback_direction.length_squared() > 0.001:
		return _current_hit_data.knockback_direction.normalized()
	var origin := global_position
	if owner_entity is Node3D:
		origin = (owner_entity as Node3D).global_position
	var delta := hurtbox.global_position - origin
	delta.y = 0.0
	if delta.length_squared() < 0.0001:
		return -global_transform.basis.z.normalized()
	return delta.normalized()
