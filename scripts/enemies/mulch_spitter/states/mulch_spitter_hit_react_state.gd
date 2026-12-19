class_name MulchSpitterHitReactState
extends EnemyState
## 0.22s Buoy Knockback Recoil.
## Returns to Move_Glide (>50% HP) or Move_GroundedHobble (<=50% HP).

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed = 0.0
	spitter.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		spitter.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * spitter.stats.light_hit_knockback_scale,
			18.0
		)

	spitter.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		spitter.stats.hit_react_duration,
		0.03,
		true
	)
	spitter.emit_vfx_event(&"led_flicker", {})


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed += delta
	if _elapsed >= spitter.stats.hit_react_duration:
		if spitter.ai.should_pursue():
			state_machine.transition_to(spitter.ai.get_locomotion_state_name())
		else:
			state_machine.transition_to(&"Idle_Hover")
