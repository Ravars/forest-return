class_name VialHaulerHitReactState
extends EnemyState
## 0.22s Sharp jolt on reverse-jointed legs.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed = 0.0
	hauler.clear_salvo_telegraphs()
	var hit_data := context.get("hit_data") as HitData
	if hit_data != null:
		hauler.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * hauler.stats.light_hit_knockback_scale)

	hauler.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		hauler.stats.hit_react_duration,
		0.03,
		true
	)
	hauler.emit_vfx_event(&"vial_hauler_hit_react", {})


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed += delta
	if _elapsed >= hauler.stats.hit_react_duration:
		if hauler.is_rack_broken:
			state_machine.transition_to(&"Panic_Run")
		elif hauler.ai.should_pursue():
			state_machine.transition_to(&"Move_Strut")
		else:
			state_machine.transition_to(&"Idle")
