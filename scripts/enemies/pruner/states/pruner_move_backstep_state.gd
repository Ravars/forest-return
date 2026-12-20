class_name PrunerMoveBackstepState
extends EnemyState
## 0.32s springy diagonal/backward hop to reset optimal Dash-Slash lane spacing.

var _elapsed: float = 0.0
var _step_dir: Vector3 = Vector3.BACK


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed = 0.0
	_step_dir = pruner.ai.compute_backstep_direction()
	pruner.start_backstep_cooldown()
	pruner.ai.flip_flank_direction()

	pruner.anim_controller.play_scaled_to_duration(
		&"Move_Backstep",
		pruner.dash_slash_data.backstep_duration,
		0.05,
		true
	)
	pruner.movement.apply_impulse(_step_dir * pruner.dash_slash_data.backstep_speed)
	pruner.emit_vfx_event(&"pruner_backstep", {"direction": _step_dir})


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed += delta
	if pruner.sensor.has_valid_target():
		pruner.movement.face_direction(pruner.sensor.get_direction_to_target(), delta)

	if _elapsed >= pruner.dash_slash_data.backstep_duration:
		pruner.movement.stop_horizontal()
		if pruner.ai.should_start_dash_slash():
			state_machine.transition_to(&"DashSlash_DoubleSnap")
		else:
			state_machine.transition_to(&"Move_Stalk")
