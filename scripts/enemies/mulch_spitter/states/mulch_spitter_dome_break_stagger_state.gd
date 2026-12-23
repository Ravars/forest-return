class_name MulchSpitterDomeBreakStaggerState
extends EnemyState
## 0.55s 50% HP Glass-Break State Change.
## Immediately interrupts Attack_Windup, shatters glass dome, drops hover to grounded,
## and transitions permanently into Move_GroundedHobble.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed = 0.0
	spitter.hide_landing_reticle()
	spitter.ai.release_claim()
	spitter.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		spitter.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * 0.75,
			15.0
		)

	spitter.anim_controller.play_scaled_to_duration(
		&"DomeBreak_Stagger",
		spitter.lob_attack.dome_break_stagger_duration,
		0.04,
		true
	)
	spitter.emit_vfx_event(&"dome_break_stagger", {})


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed += delta
	if _elapsed >= spitter.lob_attack.dome_break_stagger_duration:
		state_machine.transition_to(&"Move_GroundedHobble")
