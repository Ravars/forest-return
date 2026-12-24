class_name JunkHermitShell
extends Node3D
## A shell knocked off its hermit, flying low along the hit. Hurts enemies, never players.
## A crate breaks on the first one, a barrel blows up there, a lid cuts through them all.

signal struck(enemy: EnemyBase)

const CRATE_SCENE := "res://scenes/environment/floor1/scrap_crate.tscn"
const BARREL_SCENE := "res://scenes/environment/floor1/oil_barrel.tscn"
const START_HEIGHT := 0.35

var kind: JunkHermitEnemy.Shell
var _data: JunkHermitData
var _owner: JunkHermitEnemy = null
var _credit: Node = null
var _direction: Vector3
var _travelled: float = 0.0
var _hit: Array[EnemyBase] = []
var _spin: Node3D = null


static func launch(hermit: JunkHermitEnemy, p_kind: JunkHermitEnemy.Shell, direction: Vector3, by: Node) -> JunkHermitShell:
	var flying := JunkHermitShell.new()
	flying.kind = p_kind
	flying._data = hermit.hermit_data
	flying._owner = hermit
	flying._credit = by
	flying._direction = direction
	flying._spin = Node3D.new()
	flying.add_child(flying._spin)
	flying._add_model(hermit)
	hermit.get_parent().add_child(flying)
	flying.global_position = hermit.global_position + Vector3(0.0, START_HEIGHT, 0.0)
	return flying


func _add_model(hermit: JunkHermitEnemy) -> void:
	if kind == JunkHermitEnemy.Shell.LID:
		# The lid is skinned to the crab; without a skin its mesh sits at the rest pose.
		var source := hermit.get_shell_node(kind) as MeshInstance3D
		var lid := MeshInstance3D.new()
		lid.mesh = source.mesh
		lid.scale = (hermit.model_root.get_child(0) as Node3D).scale.abs()
		lid.position.y = -0.4 * lid.scale.y
		_spin.add_child(lid)
		return
	var model := (JunkHermitEnemy.BARREL if kind == JunkHermitEnemy.Shell.BARREL else JunkHermitEnemy.CRATE).instantiate() as Node3D
	for chunk in model.find_children("Chunk_*", "MeshInstance3D", true, false):
		(chunk as Node3D).visible = false
	model.position.y = -0.5
	_spin.position.y = 0.5
	_spin.add_child(model)


func _physics_process(delta: float) -> void:
	var step := _data.fly_speed * delta
	var from := global_position + Vector3(0.0, 0.3, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _direction * (step + 0.5), 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		_finish()
		return
	global_position += _direction * step
	_travelled += step
	var f := _travelled / _data.fly_distance
	_spin.position.y = (0.0 if kind == JunkHermitEnemy.Shell.LID else 0.5) + 0.9 * 4.0 * f * (1.0 - f) * 0.5
	if kind == JunkHermitEnemy.Shell.LID:
		_spin.rotation.y += 22.0 * delta
	else:
		_spin.rotate(_direction.cross(Vector3.UP).normalized(), -11.0 * delta)
	if _strike_enemies() or f >= 1.0:
		_finish()


## Returns true when the shell ends here.
func _strike_enemies() -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == _owner or enemy.health.is_dead or _hit.has(enemy):
			continue
		var offset := enemy.global_position - global_position
		if absf(offset.y) > 1.6 or Vector2(offset.x, offset.z).length() > _data.fly_radius:
			continue
		_hit.append(enemy)
		if kind == JunkHermitEnemy.Shell.BARREL:
			struck.emit(enemy)
			return true
		var lid := kind == JunkHermitEnemy.Shell.LID
		var hit := HitData.create(_data.lid_damage if lid else _data.crate_damage, HitData.HitStrength.HEAVY, 8.0, _direction, _get_credit(), 30.0)
		hit.hit_position = enemy.global_position + Vector3(0.0, 0.7, 0.0)
		enemy.hurtbox.receive_hit(hit)
		CentipedeFx.burst(get_parent(), hit.hit_position, CentipedeFx.SPARK, JunkHermitVfx.COLOR_GOLD, 12, 8.0, 0.3, 0.22, 8.0)
		struck.emit(enemy)
		if not lid:
			return true
	return false


func _finish() -> void:
	set_physics_process(false)
	var host := get_parent()
	if kind == JunkHermitEnemy.Shell.LID:
		var at := global_position + Vector3(0.0, 0.2, 0.0)
		CentipedeFx.burst(host, at, CentipedeFx.SHARD, Color("#4F7D5A"), 14, 6.0, 0.6, 0.26, 14.0)
		CentipedeFx.dust_ring(host, global_position - Vector3(0.0, 0.25, 0.0), 0.6, JunkHermitVfx.COLOR_DUST, 8, 2.4)
	else:
		# The room prop's own way of breaking; a barrel's blast is the room barrel's.
		var prop := (load(BARREL_SCENE if kind == JunkHermitEnemy.Shell.BARREL else CRATE_SCENE) as PackedScene).instantiate() as BreakableProp
		host.add_child(prop)
		prop.global_position = global_position - Vector3(0.0, START_HEIGHT, 0.0)
		prop.shatter(_get_credit() as Node3D)
	queue_free()


func _get_credit() -> Node:
	return _credit if is_instance_valid(_credit) else null
