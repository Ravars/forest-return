class_name PrunerQuickSnipMeleeState
extends EnemyState
## 0.45s Short-Range Defensive Shear Snap:
## Punishes players crowding the Pruner in neutral, then often follows with Move_Backstep.

var _elapsed: float = 0.0
var _hitbox_active: bool = false
var _snip_dir: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.quick_snip_data
	_elapsed = 0.0
	_hitbox_active = false

	pruner.movement.halt_immediately()
	if pruner.sensor.has_valid_target():
		_snip_dir = pruner.sensor.get_direction_to_target()
		pruner.movement.face_direction(_snip_dir, 1.0, 100.0)
	else:
		_snip_dir = -pruner.global_transform.basis.z.normalized()

	var total_dur := data.telegraph_duration + data.active_duration + data.recovery_duration
	pruner.anim_controller.play_scaled_to_duration(&"QuickSnip_Melee", total_dur, 0.04, true)
	pruner.emit_vfx_event(&"pruner_quick_snip", {"direction": _snip_dir})


func exit() -> void:
	var pruner := enemy as PrunerEnemy
	pruner.quick_snip_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.quick_snip_data
	_elapsed += delta

	var active_start := data.telegraph_duration
	var active_end := data.telegraph_duration + data.active_duration
	var total_dur := active_end + data.recovery_duration

	if not _hitbox_active and _elapsed >= active_start and _elapsed < active_end:
		_hitbox_active = true
		pruner.movement.apply_impulse(_snip_dir * data.lunge_speed)
		pruner.quick_snip_hitbox.activate(data.build_hit_data(_snip_dir, pruner))
		pruner.emit_vfx_event(&"pruner_snip_cut", {"direction": _snip_dir})
	elif _hitbox_active and _elapsed >= active_end:
		_hitbox_active = false
		pruner.quick_snip_hitbox.deactivate()

	if _elapsed >= total_dur:
		pruner.quick_snip_hitbox.deactivate()
		pruner.start_quick_snip_cooldown()
		pruner.start_state_delay(0.35)
		if pruner.is_backstep_ready() and pruner.sensor.has_valid_target() and pruner.sensor.get_distance_to_target() < pruner.ai.too_close_distance + 0.8:
			state_machine.transition_to(&"Move_Backstep")
		else:
			state_machine.transition_to(&"Move_Stalk")
