class_name CompactorScrapChunk
extends Node3D
## One lobbed scrap cube. Lands on its danger disc and hurts a player standing in it.
## Chunks of one volley share `volley`, so overlapping discs cannot hit twice.

const ARC_HEIGHT := 2.4

var _from: Vector3
var _to: Vector3
var _data: CompactorPackData
var _source: Node = null
var _volley: Array = []
var _elapsed: float = 0.0


static func lob(host: Node, from: Vector3, to: Vector3, data: CompactorPackData, source: Node, volley: Array) -> CompactorScrapChunk:
	var chunk := CompactorScrapChunk.new()
	chunk._from = from
	chunk._to = to
	chunk._data = data
	chunk._source = source
	chunk._volley = volley
	host.add_child(chunk)
	chunk.global_position = from
	return chunk


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.34
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#7A4A2A")
	mat.emission_enabled = true
	mat.emission = Color("#FF4A12")
	mat.emission_energy_multiplier = 0.8
	box.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = box
	add_child(mi)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var f := clampf(_elapsed / _data.spit_flight, 0.0, 1.0)
	global_position = _from.lerp(_to, f) + Vector3(0.0, ARC_HEIGHT * 4.0 * f * (1.0 - f), 0.0)
	rotation += Vector3(9.0, 6.0, 0.0) * delta
	if f >= 1.0:
		_land()


func _land() -> void:
	set_physics_process(false)
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null or _volley.has(player):
			continue
		var offset := player.global_position - _to
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		var target_hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if offset.length() > _data.spit_radius or target_hurtbox == null:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else (_to - _from).normalized()
		var hit := HitData.create(_data.spit_damage, HitData.HitStrength.LIGHT, 4.0, away, _source if is_instance_valid(_source) else null)
		hit.hit_position = player.global_position + Vector3(0.0, 0.8, 0.0)
		if target_hurtbox.receive_hit(hit):
			_volley.append(player)
	var host := get_parent()
	var ground := _to + Vector3(0.0, 0.08, 0.0)
	CentipedeFx.shockwave(host, ground, _data.spit_radius, Color("#FF6B2B"), 0.3)
	CentipedeFx.burst(host, ground, CentipedeFx.SHARD, Color("#B88635"), 9, 5.5, 0.55, 0.2, 15.0, Vector3.UP, 55.0)
	CentipedeFx.burst(host, ground, CentipedeFx.PUFF, CompactorVfx.COLOR_DUST, 4, 1.6, 0.5, 0.55, -0.6)
	queue_free()
