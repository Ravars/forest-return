class_name CombatDelivery
extends RefCounted
## Shared combat delivery & barrier interception helpers.
## Decouples core combat primitives (Hitbox3D, hazards, projectiles) from concrete enemy classes
## and hardcoded "Hurtbox3D" child-node names.

const BARRIER_GROUP := &"attack_barriers"


static func find_hurtbox(target: Node) -> Hurtbox3D:
	if target == null or not is_instance_valid(target):
		return null
	if &"hurtbox" in target:
		var hb := target.get(&"hurtbox") as Hurtbox3D
		if hb != null:
			return hb
	return target.get_node_or_null("Hurtbox3D") as Hurtbox3D


## Queries all registered barriers in `BARRIER_GROUP` without importing any concrete enemy script.
static func is_stopped_by_barrier(
	tree: SceneTree,
	attacker: Node3D,
	hurtbox: Hurtbox3D,
	hit_data: HitData
) -> bool:
	if tree == null or attacker == null or hurtbox == null or hit_data == null:
		return false
	for node in tree.get_nodes_in_group(BARRIER_GROUP):
		if node != null and node.has_method(&"intercepts_hit"):
			if bool(node.call(&"intercepts_hit", attacker, hurtbox, hit_data)):
				return true
	return false
