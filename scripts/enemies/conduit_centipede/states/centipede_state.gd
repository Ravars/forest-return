class_name CentipedeState
extends EnemyState
## Shared plumbing for the Conduit-Centipede's states: typed boss access and an elapsed timer.

var boss: ConduitCentipedeBoss:
	get:
		return enemy as ConduitCentipedeBoss
var data: ConduitCentipedeData:
	get:
		return boss.boss_data

var elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	elapsed = 0.0
	boss.movement.halt_immediately()
	_begin(context)


func physics_update(delta: float) -> void:
	elapsed += delta
	_tick(delta)


## Virtual: called on entry, after the timer reset and a full stop.
func _begin(_context: Dictionary) -> void:
	pass


## Virtual: called every physics frame with `elapsed` already advanced.
func _tick(_delta: float) -> void:
	pass


func phase_value(values: Array) -> Variant:
	return ConduitCentipedeData.for_phase(values, boss.current_phase)


func aim_direction() -> Vector3:
	if boss.sensor.has_valid_target():
		var dir := boss.sensor.get_direction_to_target()
		if dir.length_squared() > 0.001:
			return dir
	return boss.movement.get_forward()
