class_name ProjectileReflector
extends RefCounted
## Turns light enemy projectiles around so they fly back at whoever fired them.
## Used by the Tank's Seismic Root-Slam, Rose's Tempest, and Stalker's Twirl.
## Projectiles opt in by joining REFLECTABLE_GROUP and implementing `reflect_from_slam(player, origin)`
## or `send_back(player, push)`.

const REFLECTABLE_GROUP := &"reflectable_projectiles"
const ENEMY_HURTBOX_LAYER := 64
const REFLECTED_LIFETIME_BONUS := 1.0
## Low enough to connect with the shortest enemies.
const RETURN_HEIGHT := 0.55


## Reflects every light projectile within `radius` of `origin`. Returns the reflected nodes.
static func reflect_around(player: Node3D, origin: Vector3, radius: float) -> Array[Node3D]:
	var reflected: Array[Node3D] = []
	for candidate in _find_projectiles(player):
		var offset := candidate.global_position - origin
		if Vector2(offset.x, offset.z).length() > radius:
			continue
		if _reflect(candidate, player, origin):
			reflected.append(candidate)
	return reflected


static func compute_return_direction(node: Node3D, shooter: Node3D, origin: Vector3) -> Vector3:
	var dir := node.global_position - origin
	if is_instance_valid(shooter):
		dir = shooter.global_position - node.global_position
	dir.y = 0.0
	return dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD


static func lift_toward_shooter(node: Node3D, shooter: Node3D) -> void:
	if is_instance_valid(shooter):
		node.create_tween().tween_property(node, ^"global_position:y", shooter.global_position.y + RETURN_HEIGHT, 0.2)


static func _find_projectiles(player: Node3D) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var tree := player.get_tree()
	if tree == null:
		return found
	for node in tree.get_nodes_in_group(REFLECTABLE_GROUP):
		if node is Node3D and is_instance_valid(node) and not node.is_queued_for_deletion():
			found.append(node as Node3D)
	return found


static func _reflect(node: Node3D, player: Node3D, origin: Vector3) -> bool:
	if node.has_method(&"reflect_from_slam"):
		return bool(node.call(&"reflect_from_slam", player, origin))
	if node.has_method(&"send_back"):
		return bool(node.call(&"send_back", player, node.global_position - origin))
	return false
