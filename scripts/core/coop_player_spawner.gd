class_name CoopPlayerSpawner
extends RefCounted
## Idempotent helper that spawns Player 2 alongside Player 1 whenever
## CoopSessionManager.is_coop_enabled() is true, places all players cleanly at
## room EntryPoints, and revives downed teammates on room clear.


static func ensure_coop_players(scene_root: Node, p1: PlayerBase) -> Array[PlayerBase]:
	var players: Array[PlayerBase] = []
	if p1 == null or not is_instance_valid(p1):
		return players
	p1.player_index = 0
	players.append(p1)

	var csm := _get_session_manager(scene_root)
	if csm == null or not csm.is_coop_enabled():
		return players

	# Check if Player 2 already exists in this scene tree
	var existing_p2: PlayerBase = find_player_by_index(scene_root, 1)
	if existing_p2 != null:
		players.append(existing_p2)
		return players

	var parent := p1.get_parent()
	if parent == null:
		return players

	var p2_form := PlayerForms.get_selected(1)
	if p1 is PlayerSprout and not PlayerForms.is_unlocked(PlayerForms.SPROUT):
		p2_form = PlayerForms.SPROUT
	var p2 := PlayerForms.get_scene(p2_form).instantiate() as PlayerBase
	if p2 == null:
		return players
	p2.name = "PlayerP2"
	p2.player_index = 1
	p2.start_with_rebirth = p1.start_with_rebirth
	if p1 is PlayerSprout and p2 is PlayerSprout:
		(p2 as PlayerSprout).falls_quietly = (p1 as PlayerSprout).falls_quietly
	parent.add_child(p2)
	p2.global_position = p1.global_position + Vector3(1.8, 0.0, 0.0)
	if p1.has_method(&"refresh_coop_indicator"):
		p1.call(&"refresh_coop_indicator")
	players.append(p2)
	return players


static func find_player_by_index(context: Node, target_index: int) -> PlayerBase:
	if context == null or context.get_tree() == null:
		return null
	for node in context.get_tree().get_nodes_in_group(&"player"):
		if node is PlayerBase and is_instance_valid(node):
			var pb := node as PlayerBase
			if pb.player_index == target_index:
				return pb
	return null


static func get_all_players(context: Node) -> Array[PlayerBase]:
	var list: Array[PlayerBase] = []
	if context == null or context.get_tree() == null:
		return list
	for node in context.get_tree().get_nodes_in_group(&"player"):
		if node is PlayerBase and is_instance_valid(node):
			list.append(node as PlayerBase)
	list.sort_custom(func(a: PlayerBase, b: PlayerBase) -> bool:
		return a.player_index < b.player_index)
	return list


static func place_players_at(context: Node, origin: Vector3, face_dir: Vector3 = Vector3.FORWARD) -> void:
	var players := get_all_players(context)
	if players.is_empty():
		return
	var spacing := 1.8
	var start_x := -0.5 * spacing * float(players.size() - 1)
	for i in range(players.size()):
		var pt := players[i]
		pt.global_position = origin + Vector3(start_x + float(i) * spacing, 0.0, 0.0)
		pt.velocity = Vector3.ZERO
		if pt.movement != null:
			pt.movement.halt_immediately()
			pt.movement.snap_face_direction(face_dir)


static func revive_downed_players(context: Node, hp_ratio: float = 0.5) -> int:
	var players := get_all_players(context)
	if players.size() < 2:
		return 0
	var anchor_pos := Vector3.ZERO
	for pt in players:
		if pt.health != null and not pt.health.is_dead:
			anchor_pos = pt.global_position
			break
	var revived := 0
	for pt in players:
		if pt.health != null and pt.health.is_dead:
			pt.revive_at(anchor_pos + Vector3(1.5, 0.0, 0.0), hp_ratio)
			revived += 1
	return revived


static func _get_session_manager(node: Node) -> Node:
	if node == null or node.get_tree() == null:
		return null
	return node.get_tree().root.get_node_or_null("CoopSessionManager")
