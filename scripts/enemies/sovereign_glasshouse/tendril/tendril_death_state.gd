class_name TendrilDeathState
extends EnemyState
## Torn out: it thrashes, falls and withers.


const DURATION := 1.1
const SINK_TIME := 0.5

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	enemy.model_root.visible = true
	enemy.anim_controller.play(&"Death", 0.04, 1.0, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed > DURATION:
		enemy.model_root.position.y = -1.6 * (_elapsed - DURATION) / SINK_TIME
	if _elapsed >= DURATION + SINK_TIME:
		enemy.queue_free()
