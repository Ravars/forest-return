class_name SapSiphonTetherBreakStaggerState
extends EnemyState
## 0.50s Feedback Jolt: Triggered when tethered ally dies or Sap-Siphon takes a Heavy hit mid-channel.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed = 0.0
	siphon.release_ally_tether(true)
	siphon.start_tether_cooldown()

	var hit_data := context.get("hit_data") as HitData
	if hit_data != null:
		siphon.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * siphon.stats.heavy_stagger_knockback_scale)
	else:
		siphon.movement.halt_immediately()

	siphon.anim_controller.play_scaled_to_duration(
		&"Tether_BreakStagger",
		siphon.tether_data.break_stagger_duration,
		0.04,
		true
	)
	siphon.emit_vfx_event(&"sap_siphon_tether_break", {
		"spark_yellow": SapSiphonEnemy.COLOR_SHORT_CIRCUIT_YELLOW,
		"spark_cyan": SapSiphonEnemy.COLOR_SHORT_CIRCUIT_CYAN,
	})


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed += delta
	if _elapsed >= siphon.tether_data.break_stagger_duration:
		if siphon.ai.should_flee_from_player():
			state_machine.transition_to(&"Move_Flee")
		elif siphon.ai.is_active_combat():
			state_machine.transition_to(&"Move_Glide")
		else:
			state_machine.transition_to(&"Idle_Hover")
