class_name BarkGolemSlamWindupState
extends EnemyState
## 0.90s Overhead Slam Anticipation:
## Hoists both gauntlets overhead and expands a crimson (#FF2A5F) wedge ground decal forward.
## Tracks player until slam_tracking_lock_time (0.60s), then locks direction.

var _elapsed: float = 0.0
var _locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	_locked = false
	golem.set_frontal_block_active(false)
	golem.movement.halt_immediately()

	if golem.sensor.has_valid_target():
		var dir := golem.sensor.get_direction_to_target()
		golem.set_locked_slam_direction(dir)
		golem.movement.face_direction(dir, 1.0, 100.0)
	else:
		golem.set_locked_slam_direction(golem.movement.get_forward())

	golem.set_slam_wedge_visible(true)
	golem.anim_controller.play_scaled_to_duration(
		&"Slam_Windup",
		golem.combat_data.slam_windup_duration,
		0.06,
		true
	)
	golem.emit_vfx_event(&"bark_golem_slam_windup", {
		"color": BarkGolemEnemy.COLOR_DANGER_CRIMSON,
	})


func exit() -> void:
	var golem := enemy as BarkGolemEnemy
	golem.set_slam_wedge_visible(false)


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	var data := golem.combat_data
	_elapsed += delta

	if not _locked and _elapsed < data.slam_tracking_lock_time:
		if golem.sensor.has_valid_target():
			var dir := golem.sensor.get_direction_to_target()
			golem.set_locked_slam_direction(dir)
			golem.movement.face_direction(dir, delta, 0.85)
	elif not _locked:
		_locked = true

	if _elapsed >= data.slam_windup_duration:
		state_machine.transition_to(&"Slam_Impact")
