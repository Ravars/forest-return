class_name WeedWackerChargeWindupState
extends EnemyState
## 0.75s Charge Telegraph.
## Tracks player for the first 0.50s, then hard-locks heading for the final 0.25s.
## Draws the lane as far as the charge will really go and is uninterruptible (poise).

var _elapsed: float = 0.0
var _locked_direction: Vector3 = Vector3.FORWARD
var _heading_locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed = 0.0
	_heading_locked = false
	ww.cancel_flinch()

	_locked_direction = ww.sensor.get_direction_to_target()
	if _locked_direction.length_squared() < 0.0001:
		_locked_direction = ww.movement.get_forward()

	ww.just_spun = false
	ww.ai.note_charge_started()
	ww.movement.halt_immediately()
	ww.set_charge_rail_visible(true)
	ww.vfx.set_lane(_locked_direction, 0.0)
	ww.anim_controller.play_scaled_to_duration(
		&"Charge_Windup",
		ww.charge_attack.telegraph_duration,
		0.06,
		true
	)
	ww.emit_vfx_event(&"charge_rev_start", {"spark_color": Color.html("#FFB347")})


func exit() -> void:
	var ww := enemy as WeedWackerEnemy
	ww.set_charge_rail_visible(false)


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_elapsed += delta

	if _elapsed <= attack.tracking_lock_time and ww.sensor.has_valid_target():
		var dir := ww.sensor.get_direction_to_target()
		if dir.length_squared() > 0.0001:
			_locked_direction = dir
			ww.movement.face_direction(_locked_direction, delta, 1.5)
	elif not _heading_locked:
		_heading_locked = true
		ww.emit_vfx_event(&"charge_heading_locked", {"direction": _locked_direction})

	ww.vfx.set_lane(_locked_direction, _elapsed / attack.telegraph_duration)
	if _elapsed >= attack.telegraph_duration:
		state_machine.transition_to(&"Charge_Run", {"charge_direction": _locked_direction})
