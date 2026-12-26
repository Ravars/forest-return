class_name OasisState
extends EnemyState
## Shared plumbing for the Oasis Engine's states: typed access and an elapsed timer.

var boss: OasisEngineBoss:
	get:
		return enemy as OasisEngineBoss
var data: OasisEngineData:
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


func _begin(_context: Dictionary) -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func phase_value(values: Array) -> Variant:
	return OasisEngineData.for_phase(values, boss.current_phase)


func aim_direction() -> Vector3:
	if boss.sensor.has_valid_target():
		var direction := boss.sensor.get_direction_to_target()
		if direction.length_squared() > 0.001:
			return direction
	return boss.movement.get_forward()


## The clip for a side: +1 is its left leaf, -1 its right.
func side_clip(clip: String, side: float) -> StringName:
	return StringName("%s_%s" % [clip, "L" if side > 0.0 else "R"])
