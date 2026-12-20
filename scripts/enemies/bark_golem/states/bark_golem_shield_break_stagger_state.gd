class_name BarkGolemShieldBreakStaggerState
extends EnemyState
## 0.85s Strong Form Guard-Break: Heavy strike wrenches shield wide open,
## exposing the trunk core and transitioning into Stagger_ExposedLoop.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	golem.set_frontal_block_active(false)
	golem.set_slam_wedge_visible(false)
	golem.slam_hitbox.deactivate()
	golem.shield_bash_hitbox.deactivate()

	var hit_data := context.get("hit_data") as HitData
	if hit_data != null:
		golem.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * golem.stats.heavy_stagger_knockback_scale)
	else:
		golem.movement.halt_immediately()

	golem.anim_controller.play_scaled_to_duration(
		&"ShieldBreak_Stagger",
		golem.combat_data.shield_break_stagger_duration,
		0.04,
		true
	)
	golem.spawn_shield_break_vfx()
	golem.emit_vfx_event(&"bark_golem_shield_break", {
		"color": BarkGolemEnemy.COLOR_GUARD_BREAK_YELLOW,
	})


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed += delta
	if _elapsed >= golem.combat_data.shield_break_stagger_duration:
		state_machine.transition_to(&"Stagger_ExposedLoop")
