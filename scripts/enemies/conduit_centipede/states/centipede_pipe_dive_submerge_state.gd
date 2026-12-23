class_name CentipedePipeDiveSubmergeState
extends CentipedeState
## Plunges into the floor pipes, then hunts from below (Pipe_Hunt).


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(name, data.pipe_ambush_cooldown)
	boss.deactivate_all_attack_hitboxes()
	boss.hurtbox.invulnerable = true
	boss.set_player_body_passthrough(true)
	boss.anim_controller.play_scaled_to_duration(&"PipeDive_Submerge", data.pipe_dive_duration, 0.05, true)


func exit() -> void:
	if not boss.health.is_dead:
		boss.hurtbox.invulnerable = false
	boss.set_player_body_passthrough(false)


func _tick(_delta: float) -> void:
	if elapsed >= data.pipe_dive_duration:
		state_machine.transition_to(&"Pipe_Hunt")
