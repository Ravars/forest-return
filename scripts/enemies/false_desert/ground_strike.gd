class_name GroundStrike
extends RefCounted
## Hits every player standing in a drawn shape. Shared by the Floor 4 enemies.


## `inside` gets a player's flat offset from `origin`. Returns true when somebody was hurt.
static func hit_players(enemy: EnemyBase, origin: Vector3, damage: float, strength: HitData.HitStrength, knockback: float, inside: Callable, spared: Array[Node] = []) -> bool:
	var landed := false
	for node in enemy.get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D if player != null else null
		if target == null or spared.has(player):
			continue
		var offset := player.global_position - origin
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if not inside.call(offset):
			continue
		var away := player.global_position - enemy.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else enemy.movement.get_forward()
		var hit := HitData.create(damage, strength, knockback, away, enemy, 20.0)
		hit.hit_position = player.global_position + Vector3(0.0, 0.8, 0.0)
		if target.receive_hit(hit):
			spared.append(player)
			landed = true
	return landed


static func gap_since(frame: int) -> float:
	return float(Engine.get_physics_frames() - frame) / float(Engine.physics_ticks_per_second)
