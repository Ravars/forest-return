class_name SapSiphonGlassCrackStaggerState
extends EnemyState
## 0.45s 50% HP Glass-Break: Inverted bell-jar cracks, leaking luminous emerald droplets.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed = 0.0
	siphon.release_ally_tether(true)
	siphon.start_tether_cooldown()
	siphon.movement.halt_immediately()

	siphon.anim_controller.play_scaled_to_duration(
		&"GlassCrack_Stagger",
		siphon.tether_data.glass_crack_stagger_duration,
		0.04,
		true
	)
	siphon.emit_vfx_event(&"sap_siphon_glass_crack", {
		"color": SapSiphonEnemy.COLOR_BIO_MINT,
	})


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed += delta
	if _elapsed >= siphon.tether_data.glass_crack_stagger_duration:
		if siphon.ai.should_flee_from_player():
			state_machine.transition_to(&"Move_Flee")
		elif siphon.ai.is_active_combat():
			state_machine.transition_to(&"Move_Glide")
		else:
			state_machine.transition_to(&"Idle_Hover")
