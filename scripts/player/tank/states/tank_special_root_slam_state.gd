class_name TankSpecialRootSlamState
extends PlayerState
## Seismic Root-Slam Special (Q / E).
## Super-armor slam that activates the 360-degree RadialSlamHitbox3D around the Tank.

var _elapsed: float = 0.0
var _hitbox_triggered: bool = false


func has_super_armor() -> bool:
	var attack := player.special_attack
	if attack == null or not attack.has_super_armor:
		return false
	return _elapsed <= attack.hitbox_end_time + 0.05


func enter(_context: Dictionary = {}) -> void:
	var attack := player.special_attack
	if attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_elapsed = 0.0
	_hitbox_triggered = false
	player.start_special_cooldown()
	player.movement.halt_immediately()

	var fwd := player.movement.get_forward()
	if attack.forward_lunge_speed > 0.0:
		player.movement.apply_impulse(fwd * attack.forward_lunge_speed, 0.0, attack.lunge_friction)

	player.anim_controller.play_scaled_to_duration(
		attack.animation_name,
		attack.total_duration,
		0.05,
		true
	)
	player.emit_vfx_event(&"seismic_root_slam_windup", {
		"rune_color": Color.html("#66FFF0"),
		"sap_color": Color.html("#4DFF33"),
	})


func exit() -> void:
	player.deactivate_all_hitboxes()


func physics_update(delta: float) -> void:
	var attack := player.special_attack
	if attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_elapsed += delta
	if not _hitbox_triggered and _elapsed >= attack.hitbox_start_time and _elapsed < attack.hitbox_end_time:
		_hitbox_triggered = true
		# Direction = ZERO so Hitbox3D computes radial outward knockback per enemy!
		var hit_data := attack.build_hit_data(Vector3.ZERO, player, 1.0)
		player.radial_slam_hitbox.activate(hit_data)
		var reflected := ProjectileReflector.reflect_around(
			player, player.global_position, player.stats.projectile_reflect_radius
		)
		player.emit_vfx_event(&"seismic_root_slam_shockwave", {
			"origin": player.global_position,
			"reflected": reflected,
			"rune_color": Color.html("#66FFF0"),
			"sap_color": Color.html("#4DFF33"),
		})

	if player.radial_slam_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.radial_slam_hitbox.deactivate()

	if _elapsed >= attack.dash_cancel_window_start:
		if player.can_dash() and player.input_controller.consume_buffer(&"dash"):
			state_machine.transition_to(&"Dash_RootStep")
			return

	if _elapsed >= attack.total_duration:
		if player.input_controller.get_move_direction().length_squared() > 0.001:
			state_machine.transition_to(&"Move_Run")
		else:
			state_machine.transition_to(&"Idle_Combat")
