class_name CompactorHitReactState
extends EnemyState
## 0.20s Light/Mid hit flinch with small knockback.
## Interruptible so Fast/Mid combos can juggle-lock a Compactor before telegraph.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	compactor.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		compactor.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * compactor.stats.light_hit_knockback_scale,
			20.0
		)

	compactor.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		compactor.stats.hit_react_duration,
		0.03,
		true
	)
	compactor.emit_vfx_event(&"hit_spark", {"heavy": false, "hit_data": hit_data})


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed += delta
	if _elapsed >= compactor.stats.hit_react_duration:
		if compactor.ai.should_pursue():
			state_machine.transition_to(&"Move_Roll")
		else:
			state_machine.transition_to(&"Idle")
