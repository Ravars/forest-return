class_name GlassLight
extends RefCounted
## Follows a beam of light through a Floor 3 room: walls stop it, a Prism-Scarab splits it in three.
## Warning, beam and damage all use the same path, so they can never disagree.

const WORLD_LAYER := 1
const SPLIT_ANGLE := 0.62
const SPLIT_LENGTH := 6.5
const SCARAB_RADIUS := 0.85
const MAX_HEIGHT := 2.0


## One straight piece of light.
class Stretch:
	var from: Vector3
	var direction: Vector3
	var length: float
	## The scarab this piece ends on, or null.
	var splitter: PrismScarabEnemy = null
	## The scarab this piece comes out of, or null.
	var came_from: PrismScarabEnemy = null
	## The player turned the scarab: this piece spares the player and burns everyone else.
	var is_players: bool = false

	func get_end() -> Vector3:
		return from + direction * length

	func is_near(at: Vector3, half_width: float) -> bool:
		var offset := at - from
		if absf(offset.y) > MAX_HEIGHT:
			return false
		offset.y = 0.0
		var along := clampf(offset.dot(direction), 0.0, length)
		return (offset - direction * along).length() <= half_width


static func trace(node: Node3D, from: Vector3, direction: Vector3, length: float) -> Array[Stretch]:
	var stretches: Array[Stretch] = []
	var first := Stretch.new()
	first.from = from
	first.direction = direction
	first.length = get_free_length(node, from, direction, length)
	first.splitter = _find_splitter(node, first)
	stretches.append(first)
	if first.splitter == null:
		return stretches
	var scarab := first.splitter
	var heart := Vector3(scarab.global_position.x, from.y, scarab.global_position.z)
	first.length = maxf((heart - from).dot(direction), 0.1)
	for angle: float in [-SPLIT_ANGLE, 0.0, SPLIT_ANGLE]:
		var out := Stretch.new()
		out.direction = direction.rotated(Vector3.UP, angle)
		out.from = heart
		out.length = get_free_length(node, heart, out.direction, SPLIT_LENGTH)
		out.came_from = scarab
		out.is_players = scarab.is_turned
		stretches.append(out)
	return stretches


static func get_free_length(node: Node3D, from: Vector3, direction: Vector3, length: float) -> float:
	var hit := node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + direction * length, WORLD_LAYER))
	return length if hit.is_empty() else from.distance_to(hit.position)


## Burns everyone in the light once every `again_after` seconds; `burned` remembers when. True when a player was hit.
static func burn(source: EnemyBase, stretches: Array[Stretch], half_width: float, burned: Dictionary, player_damage: float, enemy_damage: float, turned_damage: float, again_after: float) -> bool:
	var tree := source.get_tree()
	var now := Engine.get_physics_frames()
	var wait := int(again_after * Engine.physics_ticks_per_second)
	var hit_player := false
	for stretch in stretches:
		if not stretch.is_players:
			for node in tree.get_nodes_in_group(&"player"):
				var player := node as Node3D
				if player == null or now - int(burned.get(player, -100000)) < wait or not stretch.is_near(player.global_position, half_width + 0.15):
					continue
				burned[player] = now
				var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
				var hit := HitData.create(player_damage, HitData.HitStrength.MID, 4.0, stretch.direction, source)
				hit.hit_position = player.global_position + Vector3.UP
				hit_player = target != null and target.receive_hit(hit) or hit_player
		var damage := turned_damage if stretch.is_players else enemy_damage
		if damage <= 0.0:
			continue
		for node in tree.get_nodes_in_group(&"enemies"):
			var other := node as EnemyBase
			if other == null or other == source or other == stretch.splitter or other == stretch.came_from or other.health.is_dead:
				continue
			if now - int(burned.get(other, -100000)) < wait or not stretch.is_near(other.global_position, half_width + 0.35):
				continue
			burned[other] = now
			var by: Node = tree.get_first_node_in_group(&"player") if stretch.is_players else source
			var strength := HitData.HitStrength.HEAVY if stretch.is_players else HitData.HitStrength.LIGHT
			var cut := HitData.create(damage, strength, 3.0, stretch.direction, by)
			cut.hit_position = other.global_position + Vector3.UP
			if not _is_shielded(other, stretch, cut):
				other.hurtbox.receive_hit(cut)
	return hit_player


static func _is_shielded(target: EnemyBase, stretch: Stretch, hit: HitData) -> bool:
	for node in target.get_tree().get_nodes_in_group(AegisBarrier.GROUP):
		var barrier := node as AegisBarrier
		if barrier != null and barrier.covers(stretch.from, target.global_position):
			barrier.flash_at(stretch.from)
			if stretch.is_players:
				barrier.heavy_struck.emit(hit)
			return true
	return false


static func _find_splitter(node: Node3D, stretch: Stretch) -> PrismScarabEnemy:
	var best: PrismScarabEnemy = null
	var best_along := stretch.length
	for candidate in node.get_tree().get_nodes_in_group(PrismScarabEnemy.SPLITTER_GROUP):
		var scarab := candidate as PrismScarabEnemy
		if scarab == null or scarab == node or scarab.health.is_dead or not stretch.is_near(scarab.global_position, SCARAB_RADIUS):
			continue
		var along := (scarab.global_position - stretch.from).dot(stretch.direction)
		if along > 0.3 and along < best_along:
			best = scarab
			best_along = along
	return best
