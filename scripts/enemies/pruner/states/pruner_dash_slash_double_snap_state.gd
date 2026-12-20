class_name PrunerDashSlashDoubleSnapState
extends EnemyState
## 0.55s Double-Snap Telegraph:
## Two white glint crosses (SNIP-SNIP) + crimson (#FF2A5F) diagonal dash-lane floor preview.
## Tracks player until tracking_lock_time (0.35s), then locks lane so player can dash through!

var _elapsed: float = 0.0
var _snap1_done: bool = false
var _snap2_done: bool = false
var _tracking_locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed = 0.0
	_snap1_done = false
	_snap2_done = false
	_tracking_locked = false

	pruner.movement.halt_immediately()
	if pruner.sensor.has_valid_target():
		var dir := pruner.sensor.get_direction_to_target()
		pruner.set_locked_dash_direction(dir)
		pruner.movement.face_direction(dir, 1.0, 100.0)

	pruner.set_dash_lane_visible(true)
	pruner.anim_controller.play_scaled_to_duration(
		&"DashSlash_DoubleSnap",
		pruner.dash_slash_data.telegraph_duration,
		0.05,
		true
	)
	pruner.emit_vfx_event(&"pruner_double_snap_telegraph", {
		"duration": pruner.dash_slash_data.telegraph_duration,
		"color": PrunerEnemy.COLOR_DANGER_CRIMSON,
	})


func exit() -> void:
	var pruner := enemy as PrunerEnemy
	pruner.set_dash_lane_visible(false)


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.dash_slash_data
	_elapsed += delta

	if not _tracking_locked and _elapsed < data.tracking_lock_time:
		if pruner.sensor.has_valid_target():
			var dir := pruner.sensor.get_direction_to_target()
			pruner.set_locked_dash_direction(dir)
			pruner.movement.face_direction(dir, delta)
	elif not _tracking_locked:
		_tracking_locked = true

	if not _snap1_done and _elapsed >= data.first_snap_time:
		_snap1_done = true
		pruner.spawn_double_snap_glint(1)
		pruner.emit_vfx_event(&"pruner_snap_glint", {"snap": 1})

	if not _snap2_done and _elapsed >= data.second_snap_time:
		_snap2_done = true
		pruner.spawn_double_snap_glint(2)
		pruner.emit_vfx_event(&"pruner_snap_glint", {"snap": 2})

	if _elapsed >= data.telegraph_duration:
		state_machine.transition_to(&"DashSlash_DashLoop")
