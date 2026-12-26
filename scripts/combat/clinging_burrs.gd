class_name ClingingBurrs
extends Node3D
## Burrs of 19 The Cholla-Burr stuck to a player. They prick while any is left, each falls off by itself in
## the end, and a dash throws them all onto the nearest enemies.

signal shaken(count: int)

const MAX_BURRS := 6
const TICK := 0.5
const DASH := &"Dash_RootStep"
const SFX_STICK := preload("res://assets/audio/enemies_f4/cholla_burr/cholla_burr_stick.wav")
const SFX_SHAKE := preload("res://assets/audio/enemies_f4/cholla_burr/cholla_burr_shake.wav")
## The first few times, say what to do.
const HINTS := 3

static var _hints_shown: int = 0


static func reset_hints() -> void:
	_hints_shown = 0

var player: PlayerTank
var _mesh: Mesh
var _data: ChollaBurrData
var _times: Array[float] = []
var _models: Array[Node3D] = []
var _tick := 0.0
var _source: Node = null


static func stick(p_player: PlayerTank, mesh: Mesh, data: ChollaBurrData, source: Node) -> ClingingBurrs:
	var cling := p_player.get_node_or_null(^"ClingingBurrs") as ClingingBurrs
	if cling == null or cling.is_queued_for_deletion():
		cling = ClingingBurrs.new()
		cling.name = "ClingingBurrs"
		cling.player = p_player
		p_player.add_child(cling)
		if _hints_shown < HINTS:
			_hints_shown += 1
			FloatingDamageNumber3D.spawn_text(p_player.get_parent(), p_player.global_position + Vector3.UP * 2.4, "DASH TO SHAKE OFF", ChollaBurrProjectile.COLOR_TRAIL, 0.9)
	cling._mesh = mesh
	cling._data = data
	cling._source = source
	cling._add()
	return cling


func get_count() -> int:
	return _times.size()


func _add() -> void:
	if _times.size() >= MAX_BURRS:
		_times.pop_front()
		_models.pop_front().queue_free()
	_times.append(_data.cling_time)
	var burr := ChollaBurrProjectile.make_model(_mesh)
	add_child(burr)
	var angle := _times.size() * 2.4
	burr.position = Vector3(cos(angle) * 0.42, 0.75 + 0.22 * (_times.size() % 4), sin(angle) * 0.42)
	burr.rotation = Vector3(angle, angle * 1.7, 0.0)
	burr.scale = Vector3.ONE * 0.8
	_models.append(burr)
	_play(SFX_STICK)
	CentipedeFx.burst(self, burr.global_position, CentipedeFx.STAR, DesertEnemyVfx.COLOR_HOT, 1, 0.01, 0.15, 0.8, 0.0)


func _physics_process(delta: float) -> void:
	if player.health.is_dead:
		queue_free()
		return
	if player.state_machine.get_current_state_name() == DASH:
		_shake_off()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick += TICK
		player.hurtbox.receive_hit(HitData.create(_data.cling_damage * TICK, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, _source, 0.0))
	for i in range(_times.size() - 1, -1, -1):
		_times[i] -= delta
		if _times[i] <= 0.0:
			_times.remove_at(i)
			_models.pop_at(i).queue_free()
	if _times.is_empty():
		queue_free()


func _shake_off() -> void:
	var foes: Array[EnemyBase] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.health.is_dead and enemy.global_position.distance_to(player.global_position) <= _data.shake_range:
			foes.append(enemy)
	foes.sort_custom(func(a: EnemyBase, b: EnemyBase) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	for i in _times.size():
		var angle := TAU * i / _times.size()
		ChollaBurrProjectile.fling(player, _mesh, _data, foes[i % foes.size()] if not foes.is_empty() else null, Vector3(cos(angle), 0.0, sin(angle)))
	_play(SFX_SHAKE)
	shaken.emit(_times.size())
	queue_free()


## Outlives this node, which leaves with the last burr.
func _play(stream: AudioStream) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.unit_size = 18.0
	sound.bus = &"SFX"
	player.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
