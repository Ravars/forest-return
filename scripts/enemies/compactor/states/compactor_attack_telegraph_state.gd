class_name CompactorAttackTelegraphState
extends EnemyState
## 0.40s Leap Anticipation.
## Tracks player until tracking_lock_time (0.25s), flashes teeth white right before launch,
## and can only be interrupted by Strong/Heavy hits (Stagger_Knockback).

var _elapsed: float = 0.0
var _locked_direction: Vector3 = Vector3.FORWARD
var _tooth_flash_emitted: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	_tooth_flash_emitted = false
	_locked_direction = compactor.sensor.get_direction_to_target()
	if _locked_direction.length_squared() < 0.0001:
		_locked_direction = compactor.movement.get_forward()

	compactor.ai.note_attack_started()
	compactor.movement.halt_immediately()
	compactor.set_telegraph_visible(true)
	compactor.anim_controller.play_scaled_to_duration(
		&"Attack_Telegraph",
		compactor.leap_bite_attack.telegraph_duration,
		0.05,
		true
	)
	compactor.emit_vfx_event(&"telegraph_start", {"color": Color.html("#FF9E2C")})


func exit() -> void:
	var compactor := enemy as CompactorEnemy
	compactor.set_telegraph_visible(false)


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	var attack := compactor.leap_bite_attack
	_elapsed += delta

	# Track the player until the tracking lock cutoff so dodges feel crisp and fair.
	if _elapsed <= attack.tracking_lock_time and compactor.sensor.has_valid_target():
		var dir := compactor.sensor.get_direction_to_target()
		if dir.length_squared() > 0.0001:
			_locked_direction = dir
			compactor.movement.face_direction(_locked_direction, delta, 1.8)

	compactor.vfx.set_lane_progress(_elapsed / attack.telegraph_duration)

	# 2-frame #FFFFFF tooth flash cue right before launch.
	if not _tooth_flash_emitted and _elapsed >= maxf(attack.telegraph_duration - 0.05, 0.0):
		_tooth_flash_emitted = true
		compactor.emit_vfx_event(&"tooth_flash", {"color": Color.WHITE})

	if _elapsed >= attack.telegraph_duration:
		state_machine.transition_to(&"Attack_LeapBite", {"lunge_direction": _locked_direction})
