class_name ProjectileReflector
extends RefCounted
## Turns light enemy projectiles around so they fly back at whoever fired them.
## Used by the Tank's Seismic Root-Slam.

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


static func _find_projectiles(player: Node3D) -> Array[Node3D]:
	var hosts: Array[Node] = []
	var candidates: Array[Node] = [player.get_parent(), player.get_tree().current_scene]
	# Enemies fire into their own parent, which can be a room nested inside the scene.
	for enemy in player.get_tree().get_nodes_in_group(&"enemies"):
		candidates.append(enemy.get_parent())
	for host in candidates:
		if host != null and not hosts.has(host):
			hosts.append(host)
	var found: Array[Node3D] = []
	for host in hosts:
		for child in host.get_children():
			if child is Node3D and _is_light_projectile(child) and not found.has(child):
				found.append(child as Node3D)
	return found


static func _is_light_projectile(node: Node) -> bool:
	return (
		node is ThornSeedProjectile
		or node is WoodSplinterProjectile
		or node is CyanNeedleProjectile
		or node is HomingScrapMissile
		or node is ToxicDropletProjectile
		or node is PollenSeedOrbProjectile
		or node is SludgeGlobProjectile
		or node is ChollaBurrProjectile
	)


static func _reflect(node: Node3D, player: Node3D, origin: Vector3) -> bool:
	if node is SludgeGlobProjectile:
		return (node as SludgeGlobProjectile).send_back(player, node.global_position - origin)
	if node is ChollaBurrProjectile:
		return (node as ChollaBurrProjectile).send_back(player, node.global_position - origin)
	var shooter: Node3D = null
	var hitbox: Hitbox3D = null
	if node is Area3D:
		if node.get(&"source_enemy") == player:
			return false
		shooter = node.get(&"source_enemy") as Node3D
	else:
		hitbox = (node.get(&"hitbox") if &"hitbox" in node else node.get(&"_hitbox")) as Hitbox3D
		if hitbox == null or hitbox.owner_entity == player:
			return false
		shooter = hitbox.owner_entity as Node3D

	var dir := node.global_position - origin
	if is_instance_valid(shooter):
		dir = shooter.global_position - node.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD

	if node is Area3D:
		node.set(&"velocity", dir * maxf((node.get(&"velocity") as Vector3).length(), 6.0) * 1.3)
		node.set(&"source_enemy", player)
		(node as Area3D).collision_mask = 1 | ENEMY_HURTBOX_LAYER
	else:
		var hit := hitbox._current_hit_data
		if hit != null:
			hit = hit.duplicate() as HitData
			hit.knockback_direction = dir
		node.set(&"_direction", dir)
		node.set(&"_speed", float(node.get(&"_speed")) * 1.3)
		hitbox.owner_entity = player
		hitbox.collision_mask = ENEMY_HURTBOX_LAYER
		hitbox.activate(hit)
		if &"_owner_entity" in node:
			node.set(&"_owner_entity", player)
		if node is HomingScrapMissile:
			node.set(&"_target", shooter)
		elif &"_hit_data" in node:
			# These projectiles also poll for nearby players; without hit data that check is skipped.
			node.set(&"_hit_data", null)
		node.rotation.y = atan2(-dir.x, -dir.z)
	if is_instance_valid(shooter):
		node.create_tween().tween_property(node, ^"global_position:y", shooter.global_position.y + RETURN_HEIGHT, 0.2)
	node.set(&"_elapsed", minf(float(node.get(&"_elapsed")), 0.0) - REFLECTED_LIFETIME_BONUS)
	return true
