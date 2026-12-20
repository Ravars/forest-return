class_name SapSiphonHitReactState
extends EnemyState
## 0.22s Buoyant aerial knockback sway.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed = 0.0
	var hit_data := context.get("hit_data") as HitData
	if hit_data != null:
		siphon.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * siphon.stats.light_hit_knockback_scale)

	siphon.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		siphon.stats.hit_react_duration,
		0.03,
		true
	)
	siphon.emit_vfx_event(&"sap_siphon_hit_react", {})


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed += delta
	if _elapsed >= siphon.stats.hit_react_duration:
		if siphon.ai.should_flee_from_player():
			state_machine.transition_to(&"Move_Flee")
		elif siphon.ai.is_active_combat():
			state_machine.transition_to(&"Move_Glide")
		else:
			state_machine.transition_to(&"Idle_Hover")
