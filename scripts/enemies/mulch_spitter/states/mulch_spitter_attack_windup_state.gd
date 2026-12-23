class_name MulchSpitterAttackWindupState
extends EnemyState
## 0.65s Catapult Lob Anticipation.
## Projects dashed circular landing reticle at predicted player spot, locks around 0.45s.
## Interruptible by DomeBreak_Stagger (cancels shot!) or Heavy hits.

var _elapsed: float = 0.0
var _locked_target_pos: Vector3 = Vector3.ZERO
var _reticle_locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed = 0.0
	_reticle_locked = false
	spitter.movement.stop_horizontal()

	if spitter.sensor.has_valid_target():
		spitter.ai.choose_aim()
	_locked_target_pos = spitter.ai.predict_target_landing_position()
	spitter.show_landing_reticle(_locked_target_pos)
	spitter.anim_controller.play_scaled_to_duration(
		&"Attack_Windup",
		spitter.lob_attack.telegraph_duration,
		0.06,
		true
	)
	spitter.emit_vfx_event(&"lob_windup_start", {
		"dome_glow": Color.html("#B8E827"),
		"led_color": Color.html("#FF3B30"),
	})


func exit() -> void:
	var spitter := enemy as MulchSpitterEnemy
	spitter.hide_landing_reticle()


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	var attack := spitter.lob_attack
	_elapsed += delta

	if _elapsed <= attack.tracking_lock_time and spitter.sensor.has_valid_target():
		_locked_target_pos = spitter.ai.predict_target_landing_position()
		spitter.show_landing_reticle(_locked_target_pos)
		spitter.movement.face_position(_locked_target_pos, delta, 1.4)
	elif not _reticle_locked:
		_reticle_locked = true
		spitter.emit_vfx_event(&"lob_reticle_locked", {"position": _locked_target_pos})

	if _elapsed >= attack.telegraph_duration:
		state_machine.transition_to(&"Attack_Lob", {"target_pos": _locked_target_pos})
