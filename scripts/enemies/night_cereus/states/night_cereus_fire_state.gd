class_name NightCereusFireState
extends EnemyState
## Throws the petals.

const RELEASE := 0.07
const DURATION := 0.4

var _elapsed: float = 0.0
var _fired: bool = false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_fired = false
	(enemy as NightCereusEnemy).set_closed(false)
	enemy.anim_controller.play_scaled_to_duration(&"Fire", DURATION, 0.02, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _fired and _elapsed >= RELEASE:
		_fired = true
		(enemy as NightCereusEnemy).fire_petals()
	if _elapsed >= DURATION:
		state_machine.transition_to(&"Idle_Open")
