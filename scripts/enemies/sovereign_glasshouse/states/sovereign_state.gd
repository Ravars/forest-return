class_name SovereignState
extends EnemyState
## Shared plumbing for the Sovereign Glasshouse's states: typed access and an elapsed timer.

var boss: SovereignGlasshouseBoss:
	get:
		return enemy as SovereignGlasshouseBoss
var data: SovereignGlasshouseData:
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
	return SovereignGlasshouseData.for_phase(values, boss.current_phase)


func aim_direction() -> Vector3:
	if boss.sensor.has_valid_target():
		var direction := boss.sensor.get_direction_to_target()
		direction.y = 0.0
		if direction.length_squared() > 0.001:
			return direction.normalized()
	return boss.movement.get_forward()
