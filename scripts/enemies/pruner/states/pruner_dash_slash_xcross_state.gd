class_name PrunerDashSlashXCrossState
extends EnemyState
## 0.30s Active X-Scissor Slash:
## Sweeping crimson + white-hot X-slash arc that catches players who dodge backward.

var _elapsed: float = 0.0
var _hitbox_active: bool = false
var _vfx_spawned: bool = false
var _slash_dir: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.dash_slash_data
	_elapsed = 0.0
	_hitbox_active = false
	_vfx_spawned = false
	_slash_dir = pruner.get_locked_dash_direction()
	pruner.set_player_body_passthrough(true)
	pruner.movement.apply_impulse(_slash_dir * data.xcross_forward_slide_speed, 0.0, 14.0)
	pruner.anim_controller.play_scaled_to_duration(
		&"DashSlash_XCross",
		data.xcross_duration,
		0.03,
		true
	)


func exit() -> void:
	var pruner := enemy as PrunerEnemy
	pruner.xslash_hitbox.deactivate()
	pruner.set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.dash_slash_data
	_elapsed += delta

	# Smoothly decelerate forward slash momentum
	var t := clampf(_elapsed / maxf(data.xcross_duration, 0.01), 0.0, 1.0)
	var slide := lerpf(data.xcross_forward_slide_speed, 0.0, t)
	pruner.movement.apply_impulse(_slash_dir * slide, 0.0, 12.0)

	if not _hitbox_active and _elapsed >= data.xcross_hitbox_start and _elapsed < data.xcross_hitbox_end:
		_hitbox_active = true
		var hit_data := data.build_hit_data(_slash_dir, pruner)
		pruner.xslash_hitbox.activate(hit_data)
		if not _vfx_spawned:
			_vfx_spawned = true
			pruner.spawn_xcross_slash_vfx()
			pruner.emit_vfx_event(&"pruner_xcross_slash", {
				"direction": _slash_dir,
				"color": PrunerEnemy.COLOR_DANGER_CRIMSON,
			})
	elif _hitbox_active and _elapsed >= data.xcross_hitbox_end:
		_hitbox_active = false
		pruner.xslash_hitbox.deactivate()

	if _elapsed >= data.xcross_duration:
		pruner.xslash_hitbox.deactivate()
		state_machine.transition_to(&"DashSlash_BladeLock")
