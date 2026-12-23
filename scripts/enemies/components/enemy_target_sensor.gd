class_name EnemyTargetSensor
extends Node
## Acquires and tracks the player target, provides spatial queries,
## and propagates pack aggro to nearby allies.

signal target_acquired(target: Node3D)
signal target_lost

@export var target_group: StringName = &"player"
@export var ally_group: StringName = &"enemies"

var body: Node3D
var stats: EnemyStats
var target: Node3D = null
var is_aggroed: bool = false
var _retarget_ticks: int = 0


func setup(p_body: Node3D, p_stats: EnemyStats) -> void:
	body = p_body
	stats = p_stats


func set_target(new_target: Node3D, aggro_immediately: bool = false) -> void:
	target = new_target
	if aggro_immediately and target != null:
		set_aggroed(true)


func set_aggroed(value: bool, propagate_to_pack: bool = false) -> void:
	if is_aggroed == value:
		return
	is_aggroed = value
	if is_aggroed and target != null:
		target_acquired.emit(target)
		if propagate_to_pack:
			alert_nearby_allies()
	elif not is_aggroed:
		target_lost.emit()


func update_sensor() -> Node3D:
	if body == null:
		return null

	_retarget_ticks += 1
	var target_dead := _is_target_dead(target)
	if target == null or not is_instance_valid(target) or target_dead or _retarget_ticks >= 30:
		_retarget_ticks = 0
		var nearest := _find_nearest_target()
		if nearest != null:
			target = nearest
		elif target_dead:
			target = null

	if target == null:
		if is_aggroed:
			set_aggroed(false)
		return null

	var dist := get_distance_to_target()
	var detect_range := stats.detection_range if stats else 12.0
	var leash := stats.leash_range if stats else 18.0

	if not is_aggroed and dist <= detect_range:
		set_aggroed(true, true)
	elif is_aggroed and dist > leash:
		set_aggroed(false)

	return target


func has_valid_target() -> bool:
	return target != null and is_instance_valid(target)


func get_distance_to_target() -> float:
	if body == null or not has_valid_target():
		return INF
	var a := body.global_position
	var b := target.global_position
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func get_direction_to_target() -> Vector3:
	if body == null or not has_valid_target():
		return Vector3.ZERO
	var diff := target.global_position - body.global_position
	diff.y = 0.0
	return diff.normalized() if diff.length_squared() > 0.0001 else Vector3.ZERO


func alert_nearby_allies() -> void:
	if body == null or stats == null or stats.pack_aggro_radius <= 0.0 or not has_valid_target():
		return
	var tree := body.get_tree()
	if tree == null:
		return

	var radius_sq := stats.pack_aggro_radius * stats.pack_aggro_radius
	for node in tree.get_nodes_in_group(ally_group):
		if node == body or not (node is Node3D):
			continue
		if body.global_position.distance_squared_to((node as Node3D).global_position) <= radius_sq:
			if node.has_method(&"alert_pack"):
				node.call(&"alert_pack", target)


func _is_target_dead(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return true
	if node is PlayerTank and (node as PlayerTank).health != null:
		return (node as PlayerTank).health.is_dead
	return false


func _find_nearest_target() -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	var nearest: Node3D = null
	var best_dist_sq := INF
	for node in tree.get_nodes_in_group(target_group):
		if not (node is Node3D) or _is_target_dead(node as Node3D):
			continue
		var d_sq := body.global_position.distance_squared_to((node as Node3D).global_position)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			nearest = node as Node3D
	return nearest
