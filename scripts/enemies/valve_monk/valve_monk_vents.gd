class_name ValveMonkVents
extends Node3D
## One drawn sequence of steam vents. Every disc fills until its own blast, so the order can be read
## off the floor. Turned backwards by a player it replays in gold and hurts enemies only.

signal finished(turned: bool)
signal blasted(index: int, turned: bool)

const HATCH := Color("#6E5430")
const CLEAN_UP := 0.8

var is_turned: bool = false
var points: Array[Vector3] = []
var times: Array[float] = []
var _data: ValveMonkData
var _monk: Node = null
var _credit: Node = null
var _clock: float = 0.0
var _blown: Array[bool] = []
var _discs: Array[MeshInstance3D] = []
var _hatches: Array[MeshInstance3D] = []
var _over: bool = false

static var _hatch_mesh: CylinderMesh = null


static func open(monk: ValveMonkEnemy, p_points: Array[Vector3], p_times: Array[float]) -> ValveMonkVents:
	var vents := ValveMonkVents.new()
	vents._data = monk.monk_data
	vents._monk = monk
	vents.points = p_points
	vents.times = p_times
	monk.get_parent().add_child(vents)
	return vents


func _ready() -> void:
	if _hatch_mesh == null:
		_hatch_mesh = CylinderMesh.new()
		_hatch_mesh.top_radius = 0.5
		_hatch_mesh.bottom_radius = 0.58
		_hatch_mesh.height = 0.07
		_hatch_mesh.radial_segments = 14
		var mat := StandardMaterial3D.new()
		mat.albedo_color = HATCH
		mat.metallic = 0.3
		mat.roughness = 0.55
		_hatch_mesh.material = mat
	for i in points.size():
		_blown.append(false)
		var hatch := MeshInstance3D.new()
		hatch.mesh = _hatch_mesh
		add_child(hatch)
		hatch.global_position = points[i] + Vector3(0.0, 0.035, 0.0)
		hatch.scale = Vector3.ONE * 0.05
		hatch.create_tween().tween_property(hatch, ^"scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_hatches.append(hatch)
		_discs.append(_draw(i, times[i], ValveMonkVfx.COLOR_WARN))


func _draw(i: int, duration: float, color: Color) -> MeshInstance3D:
	return CentipedeFx.telegraph(self, points[i] + Vector3(0.0, 0.09, 0.0), _data.vent_radius, maxf(duration, 0.05), color)


## Time until the last vent blows.
func get_remaining() -> float:
	var last := 0.0
	for i in points.size():
		if not _blown[i]:
			last = maxf(last, times[i])
	return maxf(last - _clock, 0.0)


## Runs the order backwards from where it stands: the vents that just blew go first.
func turn(by: Node) -> void:
	if is_turned or _over:
		return
	is_turned = true
	_credit = by
	var order: Array[int] = []
	for i in points.size():
		order.append(i)
	# Last blown first, then back in from the far end.
	order.sort_custom(func(a: int, b: int) -> bool:
		if _blown[a] != _blown[b]:
			return _blown[a]
		return times[a] > times[b] if not is_equal_approx(times[a], times[b]) else a > b)
	_clock = 0.0
	for slot in order.size():
		var i := order[slot]
		times[i] = _data.reverse_delay + _data.reverse_step * slot
		_blown[i] = false
	for i in points.size():
		if is_instance_valid(_discs[i]):
			_discs[i].queue_free()
		_discs[i] = _draw(i, times[i], ValveMonkVfx.COLOR_GOLD)


## Shuts everything, unless a player has already turned it round.
func close() -> void:
	if is_turned or _over:
		return
	for disc in _discs:
		if is_instance_valid(disc):
			disc.queue_free()
	_end()


func _physics_process(delta: float) -> void:
	if _over:
		return
	if not is_turned and (not is_instance_valid(_monk) or (_monk as ValveMonkEnemy).health.is_dead):
		close()
		return
	_clock += delta
	var left := false
	for i in points.size():
		if _blown[i]:
			continue
		if _clock >= times[i]:
			_blast(i)
		else:
			left = true
	if not left:
		_end()


func _blast(i: int) -> void:
	_blown[i] = true
	if is_instance_valid(_discs[i]):
		_discs[i].queue_free()
	var at := points[i]
	var hatch := _hatches[i]
	var tw := hatch.create_tween()
	tw.tween_property(hatch, ^"global_position", at + Vector3(0.0, 0.75, 0.0), 0.08)
	tw.tween_property(hatch, ^"global_position", at + Vector3(0.0, 0.035, 0.0), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == _monk or enemy.health.is_dead or not _covers(at, enemy.global_position):
			continue
		var hit := _make_hit(at, enemy, _data.reverse_damage if is_turned else _data.enemy_damage, HitData.HitStrength.HEAVY if is_turned else HitData.HitStrength.LIGHT)
		hit.source = _credit if is_turned and is_instance_valid(_credit) else null
		enemy.hurtbox.receive_hit(hit)
	if not is_turned:
		for node in get_tree().get_nodes_in_group(&"player"):
			var player := node as PlayerBase
			if player == null or player.health.is_dead or not _covers(at, player.global_position):
				continue
			var hit := _make_hit(at, player, _data.player_damage, HitData.HitStrength.MID)
			hit.source = _monk if is_instance_valid(_monk) else null
			player.hurtbox.receive_hit(hit)
	ValveMonkVfx.steam_blast(self, at, _data.vent_radius, is_turned)
	blasted.emit(i, is_turned)


func _make_hit(at: Vector3, body: Node3D, damage: float, strength: HitData.HitStrength) -> HitData:
	var out := body.global_position - at
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3.BACK
	var hit := HitData.create(damage, strength, 7.0, out, null, 30.0)
	hit.hit_position = body.global_position + Vector3(0.0, 0.8, 0.0)
	return hit


func _covers(at: Vector3, point: Vector3) -> bool:
	var offset := point - at
	return absf(offset.y) <= 1.5 and Vector2(offset.x, offset.z).length() <= _data.vent_radius


func _end() -> void:
	_over = true
	for hatch in _hatches:
		hatch.create_tween().tween_property(hatch, ^"scale", Vector3.ONE * 0.02, 0.25).set_delay(CLEAN_UP - 0.35)
	CentipedeFx.free_after(self, CLEAN_UP)
	finished.emit(is_turned)
