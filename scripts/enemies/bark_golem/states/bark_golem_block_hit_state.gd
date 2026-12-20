class_name BarkGolemBlockHitState
extends EnemyState
## 0.25s Frontal Shield Block reaction: braces squarely into light/mid frontal hits.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	golem.set_frontal_block_active(true)
	golem.movement.halt_immediately()
	golem.anim_controller.play_scaled_to_duration(
		&"Block_Hit",
		golem.combat_data.block_hit_duration,
		0.03,
		true
	)
	golem.emit_vfx_event(&"bark_golem_block_hit", {
		"color": BarkGolemEnemy.COLOR_BARK_AMBER,
	})


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed += delta
	if _elapsed >= golem.combat_data.block_hit_duration:
		if golem.ai.should_pursue():
			state_machine.transition_to(&"Move_Stomp")
		else:
			state_machine.transition_to(&"Idle")
