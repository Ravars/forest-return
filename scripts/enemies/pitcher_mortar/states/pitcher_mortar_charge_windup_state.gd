class_name PitcherMortarChargeWindupState
extends EnemyState
## 0.85s Pressurized Telegraph:
## Vessel inflates glowing #D4FF33, tracks player with acid-green floor target ring until lock time.
## Interruptible by Heavy hit (Stagger_LidSnap).

var _elapsed: float = 0.0
var _locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	_locked = false
	mortar.movement.halt_immediately()

	if mortar.sensor.has_valid_target():
		mortar.movement.face_direction(mortar.sensor.get_direction_to_target(), 1.0, 100.0)
		mortar.set_single_target_point(mortar.sensor.target.global_position)
	else:
		mortar.set_single_target_point(mortar.global_position + mortar.movement.get_forward() * 8.0)

	mortar.anim_controller.play_scaled_to_duration(
		&"Mortar_ChargeWindup",
		mortar.artillery_data.charge_windup_duration,
		0.05,
		true
	)
	mortar.emit_vfx_event(&"pitcher_mortar_charge", {
		"color": PitcherMortarEnemy.COLOR_ACID_GLOW,
	})


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	var data := mortar.artillery_data
	_elapsed += delta

	if not _locked and _elapsed < data.charge_tracking_lock_time:
		if mortar.sensor.has_valid_target():
			mortar.movement.face_direction(mortar.sensor.get_direction_to_target(), delta, 0.9)
			mortar.set_single_target_point(mortar.sensor.target.global_position)
	elif not _locked:
		_locked = true

	if _elapsed >= data.charge_windup_duration:
		state_machine.transition_to(&"Mortar_Fire")
