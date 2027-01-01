class_name RoseBudMark
extends Node3D
## Rosebuds growing on an enemy. They orbit it, swell as more are planted, and wither if left alone.
## PlayerRose.bloom() sets them off.

const NODE_NAME := "RoseBudMark"
const MAX_BUDS := 5
const LIFETIME := 7.0
const WITHER_TIME := 1.5

var count: int = 0
## Buds that make a full set. The Self-Bloom graft needs fewer.
var full_at: int = MAX_BUDS
var hurtbox: Hurtbox3D = null

var _enemy: EnemyBase = null
var _remaining: float = 0.0
var _radius: float = 0.6
var _buds: Array[MeshInstance3D] = []


static func find(enemy: EnemyBase) -> RoseBudMark:
	if enemy == null:
		return null
	var mark := enemy.get_node_or_null(NODE_NAME) as RoseBudMark
	return mark if mark != null and mark.count > 0 else null


static func plant(enemy: EnemyBase, struck: Hurtbox3D, amount: int, needed: int = MAX_BUDS) -> RoseBudMark:
	var mark := enemy.get_node_or_null(NODE_NAME) as RoseBudMark
	if mark == null:
		mark = RoseBudMark.new()
		mark.name = NODE_NAME
		mark._enemy = enemy
		mark.top_level = true
		enemy.add_child(mark)
		mark._measure()
	mark.hurtbox = struck
	mark._remaining = LIFETIME
	mark.full_at = needed
	mark.count = mini(mark.count + amount, needed)
	mark._sync_buds()
	return mark


func is_full() -> bool:
	return count >= full_at


func consume() -> void:
	count = 0
	name = "RoseBudMarkSpent"
	queue_free()


func _measure() -> void:
	var size := Vector3(1.0, 1.2, 1.0)
	for child in _enemy.hurtbox.get_children():
		if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
			size = (child as CollisionShape3D).shape.get_debug_mesh().get_aabb().size * _enemy.scale.abs()
			break
	_radius = clampf(maxf(size.x, size.z) * 0.5 + 0.25, 0.55, 1.9)
	set_meta(&"height", clampf(size.y * 0.75, 0.6, 2.6))
	_follow()


func _follow() -> void:
	var base := _enemy.global_position
	if is_instance_valid(hurtbox) and hurtbox != _enemy.hurtbox:
		base = Vector3(hurtbox.global_position.x, base.y, hurtbox.global_position.z)
	global_position = base + Vector3.UP * float(get_meta(&"height", 1.0))


func _sync_buds() -> void:
	while _buds.size() < count:
		var bud := RoseFx.flower(self, 0.44, true)
		bud.scale = Vector3.ONE * 0.05
		bud.create_tween().tween_property(bud, ^"scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_buds.append(bud)
	var full := is_full()
	for bud in _buds:
		var mat := bud.material_override as ShaderMaterial
		CentipedeFx.tween_param(bud.create_tween(), mat, &"open", 0.5 if not full else 0.7, 0.72 if not full else 1.0, 0.25)
		mat.set_shader_parameter(&"glow", 1.0 if full else 0.0)


func _process(delta: float) -> void:
	if not is_instance_valid(_enemy) or _enemy.health.is_dead:
		consume()
		return
	_remaining -= delta
	if _remaining <= 0.0:
		consume()
		return
	_follow()
	var time := Time.get_ticks_msec() * 0.001
	var fade := clampf(_remaining / WITHER_TIME, 0.0, 1.0)
	for i in _buds.size():
		var a := TAU * float(i) / float(_buds.size()) + time * (2.6 if is_full() else 1.3)
		_buds[i].position = Vector3(cos(a) * _radius, sin(time * 2.4 + i * 1.7) * 0.07, sin(a) * _radius)
		(_buds[i].material_override as ShaderMaterial).set_shader_parameter(&"alpha", fade)
