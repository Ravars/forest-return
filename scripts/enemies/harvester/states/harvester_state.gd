class_name HarvesterState
extends EnemyState
## Shared plumbing for the Harvester's states: typed boss access and an elapsed timer.

var boss: HarvesterBoss:
	get:
		return enemy as HarvesterBoss
var data: HarvesterBossData:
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
	return HarvesterBossData.for_phase(values, boss.current_phase)


func aim_direction() -> Vector3:
	if boss.sensor.has_valid_target():
		var dir := boss.sensor.get_direction_to_target()
		if dir.length_squared() > 0.001:
			return dir
	return boss.movement.get_forward()


func make_hit(damage: float, knockback: float, direction: Vector3 = Vector3.ZERO) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY, knockback, direction, boss)
