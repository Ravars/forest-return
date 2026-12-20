class_name BarkGolemStaggerExposedLoopState
extends EnemyState
## 1.50s Major Punish Window: Sags open with exposed trunk core taking bonus damage (1.45x).

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	golem.set_frontal_block_active(false)
	golem.movement.halt_immediately()
	golem.health.damage_multiplier = golem.combat_data.exposed_damage_multiplier
	golem.anim_controller.play(&"Stagger_ExposedLoop", 0.08, true)
	golem.emit_vfx_event(&"bark_golem_exposed_start", {
		"color": BarkGolemEnemy.COLOR_BARK_AMBER,
	})


func exit() -> void:
	var golem := enemy as BarkGolemEnemy
	golem.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed += delta
	if _elapsed >= golem.combat_data.exposed_punish_duration:
		golem.start_state_delay()
		if golem.ai.should_pursue():
			state_machine.transition_to(&"Move_Stomp")
		else:
			state_machine.transition_to(&"Idle")
