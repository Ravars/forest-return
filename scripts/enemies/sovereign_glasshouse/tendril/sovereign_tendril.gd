class_name SovereignTendril
extends EnemyBase
## Flytrap root of the Sovereign Glasshouse, sent up through a floor hatch. It cannot move: it turns, rears back
## and bites along a lane. After a bite its teeth stay in the floor for a moment, which is the time to cut it.
## Dying hurts the boss.

const HEAD_HEIGHT := 0.75

var boss: SovereignGlasshouseBoss = null
var boss_data: SovereignGlasshouseData = null

var _age: float = 0.0
var _root: Vector3 = Vector3.INF
var _skeleton: Skeleton3D = null
@onready var _head_shape: CollisionShape3D = $Hurtbox3D/Head


func _on_enemy_ready() -> void:
	if boss_data == null:
		boss_data = SovereignGlasshouseData.new()
	# Rooted in its pipe: nothing moves it, not even falling.
	movement.set_use_gravity(false)
	var skeletons := model_root.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null


func _physics_process(delta: float) -> void:
	_age += delta
	if _root == Vector3.INF:
		_root = global_position
	super._physics_process(delta)
	global_position = _root
	if _skeleton != null and not health.is_dead:
		var at := get_head_position()
		_head_shape.global_position = Vector3(at.x, global_position.y + HEAD_HEIGHT, at.z)


func get_head_position() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("Head")).origin if _skeleton != null else global_position


func is_worn_out() -> bool:
	return _age >= boss_data.tendril_lifetime


func is_leaving() -> bool:
	return health.is_dead or state_machine.get_current_state_name() == &"Withdraw"


func withdraw() -> void:
	if not is_leaving():
		state_machine.transition_to(&"Withdraw")


func hit_player(player: Node3D, damage: float, knockback: float) -> void:
	var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
	if target == null:
		return
	var away := player.global_position - global_position
	away.y = 0.0
	target.receive_hit(HitData.create(damage, HitData.HitStrength.MID, knockback, away.normalized(), self))


func get_players() -> Array[Node3D]:
	var players: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Node3D:
			players.append(node as Node3D)
	return players
