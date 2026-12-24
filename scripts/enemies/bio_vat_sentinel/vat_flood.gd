class_name VatFlood
extends Node3D
## Water out of a broken vat: shocks every enemy it reaches, then lies there and slows them. The player's doing,
## so the player is spared.

var data: BioVatSentinelData
var _left: float = 0.0
var _slowed: Array[EnemyBase] = []


func setup(p_data: BioVatSentinelData) -> void:
	data = p_data
	_left = data.flood_duration


func _ready() -> void:
	CentipedeFx.puddle.call_deferred(self, global_position, data.flood_radius, data.flood_duration, BioVatSentinelVfx.COLOR_WATER, Color("#17604B"), 0.75)


func shock(from: EnemyBase) -> void:
	CentipedeFx.shockwave(get_parent(), global_position + Vector3(0.0, 0.09, 0.0), data.flood_radius, BioVatSentinelVfx.COLOR_ARC, 0.45)
	var player := get_tree().get_first_node_in_group(&"player")
	for other in _find_enemies():
		if other == from:
			continue
		var away := other.global_position - global_position
		away.y = 0.0
		CentipedeFx.arc(get_parent(), global_position + Vector3(0.0, 0.5, 0.0), other.global_position + Vector3(0.0, 0.8, 0.0), BioVatSentinelVfx.COLOR_ARC, 0.07, 0.2)
		var hit := HitData.create(data.flood_damage, HitData.HitStrength.HEAVY, 6.0, away.normalized(), player)
		hit.hit_position = other.global_position + Vector3.UP
		other.hurtbox.receive_hit(hit)


func _physics_process(delta: float) -> void:
	_left -= delta
	var inside := _find_enemies() if _left > 0.0 else ([] as Array[EnemyBase])
	for enemy in _slowed:
		if is_instance_valid(enemy) and not inside.has(enemy):
			enemy.movement.remove_slow(self)
	for enemy in inside:
		enemy.movement.apply_slow(data.flood_slow, self)
	_slowed = inside
	if _left <= 0.0:
		queue_free()


func _exit_tree() -> void:
	for enemy in _slowed:
		if is_instance_valid(enemy):
			enemy.movement.remove_slow(self)


func _find_enemies() -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health.is_dead:
			continue
		var offset := enemy.global_position - global_position
		if absf(offset.y) < 1.5 and Vector2(offset.x, offset.z).length() <= data.flood_radius:
			found.append(enemy)
	return found
