class_name TankDashRootStepState
extends PlayerState
## Root-Step shoulder-charge dash with i-frames.
## Pressing LMB during or at the end of Root-Step chains into DashAttack_Uppercut!

var _elapsed: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD
var _dash_attack_queued: bool = false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_dash_attack_queued = false

	_dash_direction = player.input_controller.get_move_direction()
	if _dash_direction.length_squared() < 0.0001:
		_dash_direction = player.movement.get_forward()
	_dash_direction = _dash_direction.normalized()

	player.start_dash_cooldown()
	player.hurtbox.invulnerable = true
	player.movement.snap_face_direction(_dash_direction)
	player.movement.apply_impulse(
		_dash_direction * player.stats.dash_speed,
		0.0,
		player.stats.dash_friction
	)

	player.anim_controller.play_scaled_to_duration(
		&"Dash_RootStep",
		player.stats.dash_duration,
		0.03,
		true
	)
	player.emit_vfx_event(&"root_step_dash", {"color": Color.html("#4DFF33")})


func exit() -> void:
	player.hurtbox.invulnerable = false
	player.movement.brake_impulse(player.stats.dash_end_brake_friction, player.stats.move_speed * 0.3)


func physics_update(delta: float) -> void:
	_elapsed += delta

	if _elapsed >= player.stats.dash_iframe_duration:
		player.hurtbox.invulnerable = false

	if player.input_controller.consume_buffer(&"attack_light") and player.dash_attack != null:
		_dash_attack_queued = true

	# Allow early Dash-Attack flow near the end of Root-Step.
	if _dash_attack_queued and _elapsed >= player.stats.dash_duration * 0.65:
		state_machine.transition_to(&"Combo_Attack", {
			"attack_data": player.dash_attack,
			"combo_index": 1, # Can chain into Combo 2 after uppercut!
		}, true)
		return

	if _elapsed >= player.stats.dash_duration:
		if _dash_attack_queued and player.dash_attack != null:
			state_machine.transition_to(&"Combo_Attack", {
				"attack_data": player.dash_attack,
				"combo_index": 1,
			}, true)
		elif player.input_controller.get_move_direction().length_squared() > 0.001:
			state_machine.transition_to(&"Move_Run")
		else:
			state_machine.transition_to(&"Idle_Combat", {"recover_clip": &"Dash_Recover"})
