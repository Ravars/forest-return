class_name GlasswingStrafeDashBurstState
extends EnemyState

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	sk.set_player_body_passthrough(true)
	var dir := sk.get_next_strafe_direction()
	sk.movement.apply_impulse(dir * sk.combat_data.strafe_dash_speed, 0.0, 8.0)
	sk.start_attack_cooldown(sk.combat_data.cooldown)
	sk.anim_controller.play_scaled_to_duration(&"StrafeDash_Burst", sk.combat_data.strafe_dash_duration, 0.04, true)
	sk.emit_vfx_event(&"skimmer_strafe_dash", {"direction": dir})


func exit() -> void:
	(enemy as GlasswingSkimmerEnemy).set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed += delta
	if sk.sensor.has_valid_target():
		sk.movement.face_direction(sk.sensor.get_direction_to_target(), delta, 1.4)
	if _elapsed >= sk.combat_data.strafe_dash_duration:
		sk.start_state_delay()
		state_machine.transition_to(&"Move_StrafeGlide")
