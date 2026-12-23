class_name CrateDropperLoad
extends Node3D
## A crate or barrel on its way down. A crate becomes a real breakable room crate where it lands;
## a barrel goes off. Freed by a player, it hurts enemies only.

signal landed(hit_player: bool)

const CRATE_SCENE := "res://scenes/environment/floor1/scrap_crate.tscn"
const BARREL_SCENE := "res://scenes/environment/floor1/oil_barrel.tscn"
const CRATE_GROUP := &"dropped_crate"
## Blast radius of the room's own oil barrel.
const BARREL_RADIUS := 2.8
## A crate never becomes solid on top of a body this close.
const BODY_CLEARANCE := 0.95

var is_barrel: bool = false
var spares_player: bool = false
var _data: CrateDropperData
var _dropper: Node = null
var _credit: Node = null
var _from: Vector3
var _to: Vector3
var _elapsed: float = 0.0


static func drop(dropper: CrateDropperEnemy, from: Vector3, to: Vector3, freed_by: Node) -> CrateDropperLoad:
	var falling := CrateDropperLoad.new()
	falling.is_barrel = dropper.carries_barrel
	falling.spares_player = freed_by != null
	falling._data = dropper.drop_data
	falling._dropper = dropper
	falling._credit = freed_by if freed_by != null else dropper
	falling._from = from
	falling._to = Vector3(to.x, dropper.global_position.y, to.z)
	var model := (CrateDropperEnemy.BARREL if falling.is_barrel else CrateDropperEnemy.CRATE).instantiate() as Node3D
	for chunk in model.find_children("Chunk_*", "MeshInstance3D", true, false):
		(chunk as Node3D).visible = false
	falling.add_child(model)
	dropper.get_parent().add_child(falling)
	falling.global_position = from
	return falling


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var f := clampf(_elapsed / _data.fall_duration, 0.0, 1.0)
	var at := _from.lerp(_to, f)
	at.y = lerpf(_from.y, _to.y, f * f)
	global_position = at
	if f >= 1.0:
		_land()


func _land() -> void:
	set_physics_process(false)
	var hit_player := false
	if not spares_player:
		hit_player = _hurt_players(BARREL_RADIUS if is_barrel else _data.crate_radius, _data.barrel_damage if is_barrel else _data.crate_damage)
	if is_barrel:
		var barrel := _spawn(BARREL_SCENE)
		# Shaken loose, it goes off under the drone and hurts that too.
		if not spares_player and is_instance_valid(_dropper):
			barrel.blast_spares = _dropper as EnemyBase
		# Credits the player for the blast when they shook it loose.
		barrel.shatter(_credit as Node3D if is_instance_valid(_credit) else null)
	else:
		_crush_enemies()
		_leave_crate()
	landed.emit(hit_player)
	queue_free()


func _hurt_players(radius: float, damage: float) -> bool:
	var landed_hit := false
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D if player != null else null
		if target == null:
			continue
		var offset := player.global_position - _to
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > radius:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else (_to - _from).normalized()
		var hit := HitData.create(damage, HitData.HitStrength.MID, 7.0, away, _dropper if is_instance_valid(_dropper) else null, 20.0)
		hit.hit_position = player.global_position + Vector3(0.0, 1.0, 0.0)
		landed_hit = target.receive_hit(hit) or landed_hit
	return landed_hit


func _crush_enemies() -> void:
	var credit: Node = _credit if is_instance_valid(_credit) else null
	for enemy in _enemies_within(_data.crate_radius):
		var away := enemy.global_position - _to
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else Vector3.BACK
		var hit := HitData.create(_data.crate_enemy_damage, HitData.HitStrength.HEAVY, 7.0, away, credit, 40.0)
		hit.hit_position = enemy.global_position + Vector3(0.0, 0.8, 0.0)
		enemy.hurtbox.receive_hit(hit)


func _leave_crate() -> void:
	var crate := _spawn(CRATE_SCENE)
	var ground := _to + Vector3(0.0, 0.08, 0.0)
	var color := CrateDropperVfx.COLOR_GOLD if spares_player else CrateDropperVfx.COLOR_WARN
	CentipedeFx.shockwave(get_parent(), ground, _data.crate_radius, color, 0.3)
	CentipedeFx.dust_ring(get_parent(), ground, 0.7, CrateDropperVfx.COLOR_DUST, 10, 2.8)
	if _spot_is_taken(crate):
		crate.shatter(null)
		return
	crate.add_to_group(CRATE_GROUP)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is CrateDropperEnemy:
			(node as CrateDropperEnemy).add_collision_exception_with(crate)
	var standing: Array[BreakableProp] = []
	for node in get_tree().get_nodes_in_group(CRATE_GROUP):
		if node is BreakableProp and not (node as BreakableProp).is_broken:
			standing.append(node)
	if standing.size() > _data.max_crates:
		standing[0].shatter(null)


## Somebody stands there, or a wall, prop or crusher pit is in the way.
func _spot_is_taken(crate: BreakableProp) -> bool:
	for node in get_tree().get_nodes_in_group(&"player"):
		if (node as Node3D).global_position.distance_to(_to) < BODY_CLEARANCE:
			return true
	if not _enemies_within(BODY_CLEARANCE).is_empty():
		return true
	var shape := SphereShape3D.new()
	shape.radius = 0.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 256
	query.transform = Transform3D(Basis.IDENTITY, _to + Vector3(0.0, 0.55, 0.0))
	query.exclude = [crate.get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _enemies_within(radius: float) -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		# Other drones fly above it.
		if enemy == null or enemy is CrateDropperEnemy or enemy.health.is_dead:
			continue
		var offset := enemy.global_position - _to
		if absf(offset.y) <= 1.5 and Vector2(offset.x, offset.z).length() <= radius:
			found.append(enemy)
	return found


func _spawn(path: String) -> BreakableProp:
	var prop := (load(path) as PackedScene).instantiate() as BreakableProp
	get_parent().add_child(prop)
	prop.global_position = _to
	return prop
