class_name MoltenSlagHazard
extends Node3D
## Glob of molten slag lobbed by the Harvester's chimneys: marks its landing spot, hits once on
## impact, then burns as a pool until it crusts over.

signal impacted(position: Vector3)

const ARC_HEIGHT := 5.5
const TICK_INTERVAL := 0.6
const POOL_HIT_FRACTION := 0.88

var _from: Vector3 = Vector3.ZERO
var _flight_time: float = 1.0
var _radius: float = 1.6
var _impact_damage: float = 14.0
var _pool_lifetime: float = 3.0
var _tick_damage: float = 5.0
var _source: EnemyBase = null

var _elapsed: float = 0.0
var _landed: bool = false
var _next_tick: Dictionary = {}
var _glob: MeshInstance3D = null
var _warning: MeshInstance3D = null
var _pool: MeshInstance3D = null
var _trail: CPUParticles3D = null


static func launch(
	parent: Node, from: Vector3, spot: Vector3, flight_time: float, radius: float,
	impact_damage: float, pool_lifetime: float, tick_damage: float, source: EnemyBase
) -> MoltenSlagHazard:
	var hazard := MoltenSlagHazard.new()
	hazard.name = "MoltenSlagHazard"
	hazard._from = from
	hazard._flight_time = maxf(flight_time, 0.1)
	hazard._radius = radius
	hazard._impact_damage = impact_damage
	hazard._pool_lifetime = pool_lifetime
	hazard._tick_damage = tick_damage
	hazard._source = source
	parent.add_child(hazard)
	hazard.global_position = Vector3(spot.x, 0.0, spot.z)
	hazard._start()
	return hazard


func has_landed() -> bool:
	return _landed


func _start() -> void:
	_warning = CentipedeFx.telegraph(self, HarvesterFx.ground(global_position, 0.055), _radius, _flight_time, HarvesterFx.DANGER)
	_glob = HarvesterFx.glob_mesh()
	add_child(_glob)
	_glob.global_position = _from
	_trail = CentipedeFx.make_particles(CentipedeFx.PUFF, HarvesterFx.FIRE, 12, 0.5, 0.42, 0.5, -0.8)
	_trail.explosiveness = 0.0
	_trail.local_coords = false
	_glob.add_child(_trail)
	_trail.emitting = true


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if is_instance_valid(_source) and _source.health.is_dead:
		queue_free()
		return
	if not _landed:
		var f := minf(_elapsed / _flight_time, 1.0)
		var at := _from.lerp(global_position + Vector3(0.0, 0.15, 0.0), f)
		at.y += sin(f * PI) * ARC_HEIGHT
		_glob.global_position = at
		_glob.rotation += Vector3(7.0, 4.0, 0.0) * delta
		if f >= 1.0:
			_land()
		return
	if _elapsed >= _pool_lifetime:
		queue_free()
	elif _elapsed < _pool_lifetime - 0.35:
		_burn_players(_tick_damage, HitData.HitStrength.LIGHT, 0.0, POOL_HIT_FRACTION, false)


func _land() -> void:
	_landed = true
	_elapsed = 0.0
	_warning.queue_free()
	_glob.queue_free()
	_pool = CentipedeFx.ground_quad(self, HarvesterFx.ground(global_position, 0.04), _radius, HarvesterFx.POOL_SHADER)
	var mat := _pool.material_override as ShaderMaterial
	mat.set_shader_parameter(&"seed", fposmod(global_position.x * 3.7 + global_position.z * 1.9, 10.0))
	var tw := _pool.create_tween()
	CentipedeFx.tween_param(tw, mat, &"grow", 0.3, 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	CentipedeFx.tween_param(tw, mat, &"cooling", 0.0, 1.0, maxf(_pool_lifetime - 0.6, 0.1))
	CentipedeFx.tween_param(tw, mat, &"alpha", 1.0, 0.0, 0.4)
	var host := get_parent()
	var at := HarvesterFx.ground(global_position, 0.25)
	CentipedeFx.burst(host, at, CentipedeFx.DROP, HarvesterFx.FIRE, 9, 6.0, 0.5, 0.34, 14.0)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, HarvesterFx.HOT, 5, 2.4, 0.26, 0.8, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, HarvesterFx.SOOT, 5, 2.0, 0.8, 0.9, -2.0)
	CentipedeFx.shockwave(host, HarvesterFx.ground(global_position), _radius * 1.35, HarvesterFx.FIRE, 0.28)
	_burn_players(_impact_damage, HitData.HitStrength.MID, 6.0, 1.0, true)
	impacted.emit(global_position)


func _burn_players(damage: float, strength: HitData.HitStrength, knockback: float, reach: float, forced: bool) -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null or (not forced and _elapsed < float(_next_tick.get(player, 0.0))):
			continue
		var offset := player.global_position - global_position
		offset.y = 0.0
		if offset.length() > _radius * reach:
			continue
		var hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if hurtbox == null:
			continue
		_next_tick[player] = _elapsed + TICK_INTERVAL
		var push := offset.normalized() if offset.length_squared() > 0.001 else Vector3.BACK
		hurtbox.receive_hit(HitData.create(damage, strength, knockback, push, _source))
