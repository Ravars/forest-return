class_name CollectorStaggerState
extends CollectorState
## Out of balance, for one reason or another: the time to hit it.

var _time: float = 1.0


func _begin(context: Dictionary) -> void:
	_time = context.get("time", CollectorEnemy.STAGGER_TIME)
	collector.movement.halt_immediately()
	play(&"Stagger", 0.15)
	collector.set_open(true)
	collector.callout(context.get("text", "STAGGERED"), Color("#FFE14D"))


func exit() -> void:
	collector.set_open(false)


func _tick(_delta: float) -> void:
	if elapsed >= _time:
		collector.end_attack(0.4)
