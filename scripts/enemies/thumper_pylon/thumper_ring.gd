class_name ThumperRing
extends Node3D
## Ring rolling outwards along the floor from a Thumper-Pylon's weight.
## Amber hurts the player and shoves enemies about: Compactors fly up, rolling Isopods turn on the player.
## Gold, from a jammed weight, only hurts enemies and bats Isopods away.

const RING_SHADER := preload("res://assets/vfx/centipede/shaders/fx_danger_ring.gdshader")
const GROUP := &"thumper_ring"
const DUST_STEP := 0.9

var is_gold: bool = false
## Only the first ring of a slam moves enemies, or they would never get to act.
var moves_enemies: bool = false

var _data: ThumperPylonData
var _source: EnemyBase = null
var _credit: Node = null
var _radius: float = 0.0
var _next_dust: float = 0.0
## Players this slam already hurt; shared by all its rings.
var _struck: Array = []
var _passed: Array = []
var _material: ShaderMaterial = null


static func launch(pylon: ThumperPylonEnemy, at: Vector3, struck: Array, first: bool) -> ThumperRing:
	return _spawn(pylon, at, struck, first, false, pylon)


static func launch_gold(pylon: ThumperPylonEnemy, at: Vector3, credit: Node) -> ThumperRing:
	return _spawn(pylon, at, [], true, true, credit)


static func _spawn(pylon: ThumperPylonEnemy, at: Vector3, struck: Array, first: bool, gold: bool, credit: Node) -> ThumperRing:
	var ring := ThumperRing.new()
	ring._data = pylon.beat_data
	ring._source = pylon
	ring._credit = credit
	ring._struck = struck
	ring.moves_enemies = first
	ring.is_gold = gold
	ring._radius = 0.6 if gold else pylon.beat_data.slam_radius
	ring._next_dust = ring._radius
	pylon.get_parent().add_child(ring)
	ring.add_to_group(GROUP)
	ring.global_position = at
	ring._build()
	return ring


func _build() -> void:
	var quad := CentipedeFx.ground_quad(self, global_position + Vector3(0.0, 0.07, 0.0), _data.ring_reach, RING_SHADER)
	_material = quad.material_override as ShaderMaterial
	_material.set_shader_parameter(&"color", ThumperPylonVfx.COLOR_GOLD if is_gold else ThumperPylonVfx.COLOR_RING)
	_material.set_shader_parameter(&"half_width", _data.ring_half_width / _data.ring_reach)
	_update_visual()


func belongs_to(pylon: ThumperPylonEnemy) -> bool:
	return _source == pylon


func _physics_process(delta: float) -> void:
	_radius += _data.ring_speed * delta
	var source_gone := not is_instance_valid(_source) or _source.health.is_dead
	if _radius >= _data.ring_reach or (source_gone and not is_gold):
		queue_free()
		return
	_update_visual()
	if _radius >= _next_dust:
		_next_dust += DUST_STEP
		CentipedeFx.dust_ring(get_parent(), global_position + Vector3(0.0, 0.1, 0.0), _radius, ThumperPylonVfx.COLOR_DUST, 9, 0.5, 0.5, 0.4)
	if not is_gold:
		_sweep_players()
	if moves_enemies:
		_sweep_enemies()


func _sweep_players() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null or player in _passed or player in _struck or not _touches(player):
			continue
		_passed.append(player)
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if target == null:
			continue
		var hit := HitData.create(_data.ring_damage, HitData.HitStrength.MID, 5.0, _away(player), _source, 15.0)
		hit.hit_position = player.global_position + Vector3(0.0, 0.5, 0.0)
		if target.receive_hit(hit):
			_struck.append(player)


func _sweep_enemies() -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == _source or enemy in _passed or enemy.health.is_dead:
			continue
		if enemy is CrateDropperEnemy or enemy is GlasswingSkimmerEnemy or not _touches(enemy):
			continue
		_passed.append(enemy)
		_shove(enemy)


func _shove(enemy: EnemyBase) -> void:
	var away := _away(enemy)
	var credit: Node = _credit if is_instance_valid(_credit) else null
	var isopod := enemy as ScrapIsopodEnemy
	if isopod != null and isopod.state_machine.get_current_state_name() == &"Roll_AttackLoop" and not isopod.is_batted:
		if is_gold:
			isopod.bat_away(HitData.create(0.0, HitData.HitStrength.MID, 0.0, away, credit))
			isopod.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
		elif isopod.sensor.has_valid_target():
			# The bounce state draws the new route on the floor before the ball follows it.
			isopod.active_roll_direction = isopod.sensor.get_direction_to_target()
			isopod.state_machine.transition_to(&"Roll_WallBounce", {"wall_normal": away}, true)
		return
	var tossed := enemy is CompactorEnemy
	if not is_gold and not tossed:
		return
	var hit := HitData.create(_data.gold_ring_damage if is_gold else _data.toss_damage, HitData.HitStrength.MID, 5.0, away, credit, 40.0)
	hit.hit_position = enemy.global_position + Vector3(0.0, 0.4, 0.0)
	enemy.hurtbox.receive_hit(hit)
	if tossed and not enemy.health.is_dead:
		enemy.movement.apply_impulse(away * _data.toss_push, _data.toss_lift, 4.0)
	CentipedeFx.burst(get_parent(), hit.hit_position, CentipedeFx.SPARK, ThumperPylonVfx.COLOR_GOLD if is_gold else ThumperPylonVfx.COLOR_STEEL, 7, 5.0, 0.3, 0.18, 9.0)


func _touches(node: Node3D) -> bool:
	var offset := node.global_position - global_position
	return absf(offset.y) < 1.2 and absf(Vector2(offset.x, offset.z).length() - _radius) <= _data.ring_half_width


func _away(node: Node3D) -> Vector3:
	var offset := node.global_position - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.05 else Vector3.BACK


func _update_visual() -> void:
	_material.set_shader_parameter(&"radius", _radius / _data.ring_reach)
	_material.set_shader_parameter(&"alpha", smoothstep(0.0, 0.12, (_data.ring_reach - _radius) / _data.ring_reach))
