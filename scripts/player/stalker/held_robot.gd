class_name HeldRobot
extends Node3D
## A robot on the Stalker's crook. While it is held it neither thinks nor collides; the state moves it about. Hurled, it
## flies on alone, hits everyone in its way and is set free where it lands, always on solid ground of its own room.

const HELD_META := &"on_a_crook"
const SPEED := 17.0
const SHORTEST := 0.16
const ARCH := 0.9
const TUMBLE := 11.0
const BLAST := 2.3
## Who is hit on the way or by the blast takes this much of the blow.
const SHARE := 0.75

var enemy: EnemyBase = null

var _stalker: PlayerStalker = null
var _mode: ProcessMode = PROCESS_MODE_INHERIT
var _safe: Vector3 = Vector3.ZERO
var _hit: HitData = null
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _length: float = 0.0
var _struck: Array[EnemyBase] = []
var _is_over: bool = false


## Light enough, on wheels or legs, and nobody else's.
static func can_lift(robot: EnemyBase) -> bool:
	return not robot.is_immune_to_root_bind() and robot.stats.move_speed > 0.0 and robot.stats.knockback_resistance <= 0.65


static func take(stalker: PlayerStalker, robot: EnemyBase, hit: HitData) -> HeldRobot:
	var held := HeldRobot.new()
	held._stalker = stalker
	held.enemy = robot
	held._safe = robot.global_position
	PlayerPowers.of(stalker).room_node().add_child(held)
	# Out of whatever it was doing, or a beam or a warning would stay behind.
	var machine := robot.state_machine
	if machine.has_state(&"Hit_React"):
		machine.transition_to(&"Hit_React", {"hit_data": hit}, true)
	else:
		machine.transition_to(StringName(machine.initial_state_path), {}, true)
	robot.movement.halt_immediately()
	held._mode = robot.process_mode
	robot.process_mode = Node.PROCESS_MODE_DISABLED
	robot.set_meta(HELD_META, true)
	robot.health.died.connect(held._on_died)
	return held


func move(to: Vector3) -> void:
	if is_instance_valid(enemy) and not _is_over:
		enemy.global_position = to


## Lets go where it is, or as close to that as there is room.
func drop() -> void:
	if _is_over:
		return
	_set_free(_stalker.landing_spot(_direction_to_it(), _flat_distance()) if is_instance_valid(_stalker) else _safe)


func hurl(hit: HitData, to: Vector3) -> void:
	_hit = hit
	_from = enemy.global_position
	_to = to
	_length = maxf(_from.distance_to(_to) / SPEED, SHORTEST)


func _physics_process(delta: float) -> void:
	if _is_over or _hit == null:
		return
	if not is_instance_valid(enemy):
		_is_over = true
		queue_free()
		return
	_time += delta
	var t := minf(_time / _length, 1.0)
	enemy.global_position = _from.lerp(_to, t) + Vector3.UP * sin(PI * t) * ARCH
	if enemy.model_root != null:
		enemy.model_root.rotation.x = -TUMBLE * _time if t < 1.0 else 0.0
	_strike_around(PlayerStalker._half_width(enemy.hurtbox) + 0.35)
	if t >= 1.0:
		_land()


func _strike_around(reach: float) -> void:
	if not is_instance_valid(_stalker):
		return
	for other in _stalker._living_enemies():
		if other in _struck:
			continue
		var offset := other.global_position - enemy.global_position
		if absf(offset.y) > 2.5 or Vector2(offset.x, offset.z).length() > reach + PlayerStalker._half_width(other.hurtbox):
			continue
		_struck.append(other)
		offset.y = 0.0
		var away := (_to - _from) * Vector3(1, 0, 1) + offset
		_deliver(other, away.normalized(), SHARE)


func _deliver(target: EnemyBase, direction: Vector3, share: float) -> void:
	var delivered := _hit.duplicate_for_delivery(direction, _stalker, target.hurtbox.global_position)
	delivered.damage *= share
	delivered.poise_damage *= share
	if target.hurtbox.receive_hit(delivered) and is_instance_valid(_stalker):
		_stalker._on_attack_hit_landed(target.hurtbox, delivered)


func _land() -> void:
	var thrown := enemy
	_strike_around(BLAST)
	_set_free(_to)
	if is_instance_valid(_stalker):
		_stalker.emit_vfx_event(&"crook_crash", {"position": _to, "radius": BLAST})
	# Its areas are back with the next physics frame, so the blow goes past them.
	if is_instance_valid(thrown) and not thrown.health.is_dead:
		_deliver(thrown, Vector3.ZERO, 1.0)


func _set_free(at: Vector3) -> void:
	if _is_over:
		return
	_is_over = true
	if is_instance_valid(enemy) and enemy.is_inside_tree():
		enemy.health.died.disconnect(_on_died)
		enemy.remove_meta(HELD_META)
		enemy.process_mode = _mode
		enemy.global_position = at
		enemy.velocity = Vector3.ZERO
		enemy.movement.halt_immediately()
		if enemy.model_root != null:
			enemy.model_root.rotation.x = 0.0
	queue_free()


## Something else finished it off in the air: it falls down as scrap.
func _on_died(_killing_hit: HitData) -> void:
	_set_free.call_deferred(_stalker.landing_spot(_direction_to_it(), _flat_distance()) if is_instance_valid(_stalker) else _safe)


func _direction_to_it() -> Vector3:
	var way := enemy.global_position - _stalker.global_position
	way.y = 0.0
	return way.normalized() if way.length() > 0.05 else _stalker.movement.get_forward()


func _flat_distance() -> float:
	var way := enemy.global_position - _stalker.global_position
	return Vector2(way.x, way.z).length()


func _exit_tree() -> void:
	if not _is_over:
		_set_free(_safe)
