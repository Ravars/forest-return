class_name ScrapMagpieBomb
extends Node3D
## A beakful of scrap thrown at the player. Whatever misses stays behind as scrap for the taking.

signal landed(hit_player: bool)

const ARC_HEIGHT := 0.9

var _magpie: ScrapMagpieEnemy = null
var _data: ScrapMagpieData
var _from: Vector3
var _to: Vector3
var _elapsed: float = 0.0


static func toss(magpie: ScrapMagpieEnemy, from: Vector3, to: Vector3) -> ScrapMagpieBomb:
	var bomb := ScrapMagpieBomb.new()
	bomb._magpie = magpie
	bomb._data = magpie.magpie_data
	bomb._from = from
	bomb._to = Vector3(to.x, magpie.global_position.y, to.z)
	CompactorScrapPile.build_cubes(bomb)
	magpie.get_parent().add_child(bomb)
	bomb.global_position = from
	return bomb


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var f := clampf(_elapsed / _data.bomb_flight, 0.0, 1.0)
	global_position = _from.lerp(_to, f) + Vector3(0.0, ARC_HEIGHT * 4.0 * f * (1.0 - f), 0.0)
	rotation += Vector3(7.0, 5.0, 0.0) * delta
	if f >= 1.0:
		_land()


func _land() -> void:
	set_physics_process(false)
	var hit_player := false
	var source: Node = _magpie if is_instance_valid(_magpie) else null
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D if player != null else null
		if target == null:
			continue
		var offset := player.global_position - _to
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > _data.bomb_radius:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else ((_to - _from) * Vector3(1, 0, 1)).normalized()
		var hit := HitData.create(_data.bomb_damage, HitData.HitStrength.MID, 6.0, away, source)
		hit.hit_position = player.global_position + Vector3(0.0, 0.9, 0.0)
		hit_player = target.receive_hit(hit) or hit_player
	ScrapMagpieVfx.bomb_impact(get_parent(), _to, _data.bomb_radius)
	if not hit_player:
		CompactorScrapPile.drop(get_parent(), _to)
	landed.emit(hit_player)
	queue_free()
