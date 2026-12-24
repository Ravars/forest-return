class_name MirrorLilyMendState
extends EnemyState
## Shakes itself and grows new glass over the cracks.

const DURATION := 0.6

var _left: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	_left = DURATION
	lily.anim_controller.play_scaled_to_duration(&"Mend", DURATION, 0.06, true)


func physics_update(delta: float) -> void:
	var lily := enemy as MirrorLilyEnemy
	_left -= delta
	lily.movement.stop_horizontal()
	if _left <= 0.0:
		# Glass that only missed its shot keeps the cracks it already had.
		if lily.bounce_count >= lily.lily_data.bounces_to_crack:
			lily.mend()
		lily.emit_vfx_event(&"mended", {})
		state_machine.transition_to(&"Drift_Move")
