class_name BarkGolemHitReactState
extends EnemyState
## 0.24s Unblocked flank/back flinch reaction.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	golem.set_frontal_block_active(false)
	var hit_data := context.get("hit_data") as HitData
	if hit_data != null:
		golem.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * golem.stats.light_hit_knockback_scale)

	golem.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		golem.stats.hit_react_duration,
		0.03,
		true
	)
	golem.emit_vfx_event(&"bark_golem_hit_react", {})


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed += delta
	if _elapsed >= golem.stats.hit_react_duration:
		if golem.ai.should_pursue():
			state_machine.transition_to(&"Move_Stomp")
		else:
			state_machine.transition_to(&"Idle")
