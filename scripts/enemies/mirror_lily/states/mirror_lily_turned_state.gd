class_name MirrorLilyTurnedState
extends EnemyState
## Spun round by the player: the glass keeps facing away from where the hit came from for a while.

const SPIN_TIME := 0.45

var _elapsed: float = 0.0
var _holding: bool = false


func enter(_context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	_elapsed = 0.0
	_holding = false
	lily.is_turned = true
	lily.movement.halt_immediately()
	lily.anim_controller.play_scaled_to_duration(&"Turned_Spin", SPIN_TIME, 0.02, true)


func exit() -> void:
	(enemy as MirrorLilyEnemy).is_turned = false


func physics_update(delta: float) -> void:
	var lily := enemy as MirrorLilyEnemy
	_elapsed += delta
	lily.movement.stop_horizontal()
	if not _holding and _elapsed >= SPIN_TIME:
		_holding = true
		lily.anim_controller.play(&"Turned_Hold", 0.08)
	# A shot already on its way to this glass is always waited for.
	var waiting := lily.ai.find_aiming_shooter() != null and _elapsed < lily.lily_data.turned_max_duration
	if _elapsed >= lily.lily_data.turned_duration and not waiting:
		state_machine.transition_to(&"Drift_Move")
