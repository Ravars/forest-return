class_name SludgeCarrier
extends Node
## Sludge stuck to an enemy that raced through a puddle. A rolling Isopod drips a trail of it;
## a Weed-Wacker cannot brake on it, skids past its lane and crashes if a wall is in the way.

const NODE_NAME := "SludgeCarrier"
## How long a charge keeps its wet boots after leaving the puddle.
const WET_TIME := 0.7
const MAX_SKID_TIME := 1.0

var _enemy: EnemyBase
var _attack: MulchSpitterAttackData
var _serves_player: bool = false
var _drips_left: int = 0
var _last_drip: Vector3 = Vector3.ZERO
var _wet: float = 0.0
var _direction: Vector3 = Vector3.ZERO
var _skidding: bool = false
var _skid_time: float = 0.0


static func smear(enemy: EnemyBase, puddle: AcidMossPuddle) -> void:
	var state := enemy.state_machine.get_current_state_name()
	var rolls := enemy is ScrapIsopodEnemy and state == &"Roll_AttackLoop"
	var charges := enemy is WeedWackerEnemy and state == &"Charge_Run"
	if not (rolls or charges):
		return
	var carrier := enemy.get_node_or_null(NODE_NAME) as SludgeCarrier
	if carrier == null:
		carrier = SludgeCarrier.new()
		carrier.name = NODE_NAME
		carrier._enemy = enemy
		enemy.add_child(carrier)
	carrier._attack = puddle.attack
	carrier._serves_player = puddle.serves_player
	carrier._drips_left = puddle.attack.isopod_drips
	carrier._last_drip = enemy.global_position
	carrier._wet = WET_TIME


func _physics_process(delta: float) -> void:
	if _enemy.health.is_dead:
		queue_free()
	elif _enemy is ScrapIsopodEnemy:
		_drip()
	else:
		_skid(delta)


func _drip() -> void:
	if _drips_left <= 0 or _enemy.state_machine.get_current_state_name() != &"Roll_AttackLoop":
		queue_free()
		return
	var at := _enemy.global_position
	if at.distance_to(_last_drip) < _attack.drip_spacing:
		return
	AcidMossPuddle.spawn(_enemy.get_parent(), _last_drip, _attack, _attack.drip_radius, _attack.drip_duration, _serves_player, true)
	_last_drip = at
	_drips_left -= 1


func _skid(delta: float) -> void:
	var state := _enemy.state_machine.get_current_state_name()
	if not _skidding:
		_wet -= delta
		if state == &"Charge_Run":
			var velocity := Vector3(_enemy.velocity.x, 0.0, _enemy.velocity.z)
			if velocity.length() > 1.0:
				_direction = velocity.normalized()
		if state == &"Charge_Brake" and _direction != Vector3.ZERO:
			_skidding = true
			_enemy.movement.apply_impulse(_direction * _attack.skid_speed, 0.0, _attack.skid_friction)
		elif _wet <= 0.0 or state != &"Charge_Run":
			queue_free()
		return
	_skid_time += delta
	if _skid_time > MAX_SKID_TIME or not state in [&"Charge_Brake", &"Move_Walk", &"Idle"]:
		queue_free()
	elif _enemy.movement.has_hit_wall_along(_direction, 0.45, 1):
		_enemy.state_machine.transition_to(&"WallCrash_Impact", {"charge_direction": _direction})
		queue_free()
