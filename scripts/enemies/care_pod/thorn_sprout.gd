class_name ThornSprout
extends Node3D
## Where a rooting thorn seed came down: a short floor warning, then thorns burst out, hurt whoever
## stands there (player or enemy) and leave a ThornBush.

signal erupted(bush: ThornBush)

const COLOR_WARN := Color("#FF9E2C")
const COLOR_LEAF := Color("#3F6424")
const COLOR_STEM := Color("#2E3B1C")

var _attack: CarePodAttackData
var _planter: Node = null
var _elapsed: float = 0.0


static func plant(host: Node, at: Vector3, attack: CarePodAttackData, planter: Node) -> ThornSprout:
	var sprout := ThornSprout.new()
	sprout._attack = attack
	sprout._planter = planter
	host.add_child(sprout)
	sprout.global_position = at
	var disc := CentipedeFx.telegraph(host, at + Vector3(0.0, 0.08, 0.0), attack.sprout_radius, attack.sprout_delay, COLOR_WARN)
	CentipedeFx.free_after(disc, attack.sprout_delay)
	CentipedeFx.burst(host, at + Vector3.UP * 0.1, CentipedeFx.PETAL, COLOR_LEAF, 4, 2.0, 0.5, 0.16, 6.0)
	return sprout


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _attack.sprout_delay:
		_erupt()


func _erupt() -> void:
	var source: Node = _planter if is_instance_valid(_planter) else null
	for group: StringName in [&"player", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is CarePodEnemy or node is CrateDropperEnemy or node is GlasswingSkimmerEnemy:
				continue
			var target := node as Node3D
			var offset := target.global_position - global_position
			if absf(offset.y) > 1.0 or Vector2(offset.x, offset.z).length() > _attack.sprout_radius:
				continue
			var hurtbox := target.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
			if hurtbox == null:
				continue
			offset.y = 0.0
			var hit := HitData.create(_attack.sprout_damage, HitData.HitStrength.LIGHT, 5.0, offset.normalized(), source)
			hit.hit_position = target.global_position + Vector3.UP * 0.5
			hurtbox.receive_hit(hit)
	CentipedeFx.burst(get_parent(), global_position + Vector3.UP * 0.2, CentipedeFx.SHARD, COLOR_STEM, 10, 6.0, 0.5, 0.2, 13.0, Vector3.UP, 50.0)
	CentipedeFx.shockwave(get_parent(), global_position + Vector3.UP * 0.09, _attack.sprout_radius, COLOR_WARN, 0.24)
	erupted.emit(ThornBush.grow(get_parent(), global_position))
	queue_free()
