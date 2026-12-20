class_name PitcherMortarStaggerLidSnapState
extends EnemyState
## 0.55s Heavy Interrupt: Slams lid shut onto the crimson rim, cancelling any queued artillery shot!

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	mortar.clear_target_rings()
	mortar.movement.halt_immediately()
	mortar.start_attack_cooldown(mortar.artillery_data.cooldown * 0.7)
	mortar.anim_controller.play_scaled_to_duration(
		&"Stagger_LidSnap",
		mortar.artillery_data.lid_snap_stagger_duration,
		0.04,
		true
	)
	mortar.emit_vfx_event(&"pitcher_mortar_lid_snap", {
		"color": PitcherMortarEnemy.COLOR_CRIMSON_RIM,
	})


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed += delta
	if _elapsed >= mortar.artillery_data.lid_snap_stagger_duration:
		state_machine.transition_to(&"Idle")
