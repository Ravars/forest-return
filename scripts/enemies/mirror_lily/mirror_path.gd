class_name MirrorPath
extends RefCounted
## Follows a straight shot through the room: walls stop it, a Mirror-Lily's glass bounces it.
## The warning on the floor and the shot itself both use this, so they can never disagree.

const WORLD_LAYER := 1
const MAX_BOUNCES := 3
const MIN_AFTER_BOUNCE := 9.0


## One straight stretch of a shot.
class Leg:
	var from: Vector3
	var direction: Vector3
	var length: float
	## The glass this stretch ends on, or null.
	var mirror: MirrorLilyEnemy = null
	## The glass this stretch comes from, or null.
	var came_from: MirrorLilyEnemy = null
	## The player turned the glass, so this stretch spares the player and hurts everyone else.
	var is_players: bool = false

	func get_end() -> Vector3:
		return from + direction * length

	func is_near(target: Vector3, half_width: float, max_height: float = 2.2) -> bool:
		var offset := target - from
		if absf(offset.y) > max_height:
			return false
		offset.y = 0.0
		var along := offset.dot(direction)
		return along >= 0.0 and along <= length and (offset - direction * along).length() <= half_width


static func trace(tree: SceneTree, from: Vector3, direction: Vector3, length: float, shooter: MirrorLilyEnemy = null) -> Array[Leg]:
	var legs: Array[Leg] = []
	var left := length
	var last := shooter
	var players := false
	while legs.size() <= MAX_BOUNCES:
		var leg := Leg.new()
		leg.from = from
		leg.direction = direction
		leg.is_players = players
		leg.came_from = last
		leg.length = _free_length(tree, from, direction, left)
		leg.mirror = find_mirror(tree, from, direction, leg.length, last)
		legs.append(leg)
		if leg.mirror == null or legs.size() > MAX_BOUNCES:
			leg.mirror = null
			break
		leg.length = leg.mirror.get_crossing(from, direction)
		from = leg.get_end()
		left = maxf(left - leg.length, MIN_AFTER_BOUNCE)
		direction = leg.mirror.reflect(direction)
		players = players or leg.mirror.is_turned
		last = leg.mirror
	return legs


## Nearest glass on the way, or null.
static func find_mirror(tree: SceneTree, from: Vector3, direction: Vector3, length: float, ignored: MirrorLilyEnemy = null) -> MirrorLilyEnemy:
	var best: MirrorLilyEnemy = null
	var best_distance := length
	for node in tree.get_nodes_in_group(MirrorLilyEnemy.MIRROR_GROUP):
		var lily := node as MirrorLilyEnemy
		if lily == null or lily == ignored:
			continue
		var distance := lily.get_crossing(from, direction)
		if distance >= 0.0 and distance <= best_distance:
			best = lily
			best_distance = distance
	return best


static func is_clear(node: Node3D, from: Vector3, to: Vector3) -> bool:
	return node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER)).is_empty()


## Tells every glass along the way that it has bounced a shot.
static func notify_bounces(legs: Array[Leg]) -> void:
	for i in legs.size() - 1:
		legs[i].mirror.register_bounce(legs[i].get_end(), legs[i + 1].direction)


## The player's stretch of a shot: hurts any enemy, but an Aegis wall still stops it from the front.
static func strike_enemy(leg: Leg, target: EnemyBase, damage: float, poise: float, knockback: float) -> bool:
	var player := target.get_tree().get_first_node_in_group(&"player")
	var hit := HitData.create(damage, HitData.HitStrength.HEAVY, knockback, leg.direction, player, poise)
	hit.hit_position = target.global_position + Vector3(0.0, 1.0, 0.0)
	for node in target.get_tree().get_nodes_in_group(AegisBarrier.GROUP):
		var barrier := node as AegisBarrier
		if barrier != null and barrier.covers(leg.from, target.global_position):
			barrier.flash_at(leg.from)
			barrier.heavy_struck.emit(hit)
			return false
	return target.hurtbox.receive_hit(hit)


static func _free_length(tree: SceneTree, from: Vector3, direction: Vector3, length: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length, WORLD_LAYER)
	var hit := tree.root.get_world_3d().direct_space_state.intersect_ray(query)
	return length if hit.is_empty() else from.distance_to(hit.position)
