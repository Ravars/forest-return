class_name CollectorLungeStuckState
extends CollectorState
## The saw sits in the floor and it heaves at it with both hands: the moment to hit it, and every hit counts more.

const TIME := 1.7
const PULL := 0.35

var _is_free: bool = false


func _begin(_context: Dictionary) -> void:
	_is_free = false
	play(&"Lunge_Stuck", 0.05)
	collector.set_open(true)
	collector.callout("STUCK")
	collector.shake(0.25)
	SharedFx.burst(host(), ground(collector.lunge_direction * 1.3), SharedFx.SPARK, CollectorEnemy.COLOR_SPARK, 16, 8.0, 0.4, 0.3, 10.0)


func exit() -> void:
	collector.set_open(false)


func _tick(_delta: float) -> void:
	if elapsed >= TIME and not _is_free:
		_is_free = true
		play(&"Pull_Free", 0.08)
		SharedFx.burst(host(), ground(collector.lunge_direction * 1.3), SharedFx.SHARD, Color("#8B8174"), 10, 7.0, 0.5, 0.3, 14.0)
	if elapsed >= TIME + PULL:
		collector.end_attack(0.6)
