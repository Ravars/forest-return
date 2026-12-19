class_name TankHeavyChargeState
extends PlayerState
## Timber-Breaker Charge state: Heavy_ChargeStart -> Heavy_ChargeLoop.
## Builds charge_ratio (0..1) while RMB is held, emits rune charge progress,
## and releases into Heavy_ReleaseSlam on release or full charge.

var _elapsed: float = 0.0
var _loop_started: bool = false
var _max_ping_emitted: bool = false
var _aim_dir: Vector3 = Vector3.FORWARD


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_loop_started = false
	_max_ping_emitted = false
	_aim_dir = player.input_controller.get_aim_direction(player.movement.get_forward())

	player.movement.halt_immediately()
	player.charge_progress_changed.emit(0.0)
	player.anim_controller.play_scaled_to_duration(
		&"Heavy_ChargeStart",
		player.stats.heavy_charge_start_duration,
		0.05,
		true
	)
	player.emit_vfx_event(&"heavy_charge_start", {"rune_color": Color.html("#66FFF0")})


func exit() -> void:
	player.charge_progress_changed.emit(0.0)


func physics_update(delta: float) -> void:
	_elapsed += delta

	# Allow slow aim adjustment while charging.
	var aim := player.input_controller.get_aim_direction(_aim_dir)
	if aim.length_squared() > 0.0001:
		_aim_dir = aim
		player.movement.face_direction(_aim_dir, delta, 0.5)

	if not _loop_started and _elapsed >= player.stats.heavy_charge_start_duration:
		_loop_started = true
		player.anim_controller.play(&"Heavy_ChargeLoop", 0.06, 1.0, true)

	var max_time := maxf(player.stats.heavy_max_charge_time, 0.1)
	var ratio := clampf(_elapsed / max_time, 0.0, 1.0)
	player.charge_progress_changed.emit(ratio)

	if not _max_ping_emitted and ratio >= 1.0:
		_max_ping_emitted = true
		player.emit_vfx_event(&"heavy_charge_max", {"rune_color": Color.html("#66FFF0")})

	# Dash cancel out of charge if needed.
	if player.input_controller.consume_buffer(&"dash") and player.can_dash():
		state_machine.transition_to(&"Dash_RootStep")
		return

	# Release into Timber-Breaker once RMB is released (after minimum start frame).
	if not player.input_controller.is_action_held(&"attack_heavy") and _elapsed >= 0.08:
		state_machine.transition_to(&"Heavy_ReleaseSlam", {
			"charge_ratio": ratio,
			"aim_direction": _aim_dir,
		}, true)
