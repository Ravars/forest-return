class_name CompactorStaggerKnockbackState
extends EnemyState
## 0.45s Heavy displacement slide triggered by Strong form / heavy hits.
## Cancels Attack_Telegraph and is interruptible by Death only.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	compactor.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		compactor.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * compactor.stats.heavy_stagger_knockback_scale,
			11.0
		)

	compactor.anim_controller.play_scaled_to_duration(
		&"Stagger_Knockback",
		compactor.stats.stagger_duration,
		0.04,
		true
	)
	compactor.emit_vfx_event(&"stagger_scrape_sparks", {})


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed += delta
	if _elapsed >= compactor.stats.stagger_duration:
		if compactor.ai.should_pursue():
			state_machine.transition_to(&"Move_Roll")
		else:
			state_machine.transition_to(&"Idle")
