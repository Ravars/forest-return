class_name RootHedge
extends Node3D
## The row of roots a Tank's last swing raises (graft Root Hedge). It lets players through; robots that touch it
## are hurt and held for a moment. A new hedge takes the place of the old one.

const HALF_WIDTH := 2.3
const HALF_DEPTH := 0.9
const LIFE := 3.5
const HOLD := 0.7
## An enemy it let go of has this long to get away.
const AGAIN := 1.6
const SCAN := 0.1
const ROOTS := 7

var _powers: PlayerPowers = null
var _damage: float = 0.0
var _scan: float = 0.0
var _clock: float = 0.0
var _free_at: Dictionary = {} # enemy instance id -> time it can be caught again


static func grow(at: Vector3, facing: Vector3, powers: PlayerPowers, damage: float) -> RootHedge:
	var hedge := RootHedge.new()
	hedge._powers = powers
	hedge._damage = damage
	powers.room_node().add_child(hedge)
	hedge.global_position = at
	hedge.rotation.y = atan2(-facing.x, -facing.z)
	for i in ROOTS:
		var side := lerpf(-HALF_WIDTH, HALF_WIDTH, float(i) / (ROOTS - 1))
		var spot := hedge.to_global(Vector3(side, 0.0, randf_range(-0.25, 0.25)))
		TankFx.root_spike(hedge, spot, atan2(-facing.z, facing.x), 10.0, randf_range(1.7, 2.3), 0.02 * absf(i - ROOTS / 2.0), LIFE - 0.4)
	return hedge


func _physics_process(delta: float) -> void:
	_clock += delta
	_scan -= delta
	if _clock >= LIFE or not is_instance_valid(_powers):
		queue_free()
		return
	if _scan > 0.0:
		return
	_scan = SCAN
	for enemy in _powers.enemies_near(global_position, HALF_WIDTH + 1.0):
		var local := to_local(enemy.global_position)
		if absf(local.x) > HALF_WIDTH + 0.4 or absf(local.z) > HALF_DEPTH:
			continue
		if _clock < float(_free_at.get(enemy.get_instance_id(), 0.0)):
			continue
		_free_at[enemy.get_instance_id()] = _clock + AGAIN
		RootBindEffect.apply(enemy, HOLD)
		_powers.sting(enemy, _damage, &"root_hedge")
