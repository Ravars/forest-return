class_name TankHeavyChargeState
extends PlayerState
## Timber-Breaker Charge state: Heavy_ChargeStart -> Heavy_ChargeLoop.
## Builds charge_ratio (0..1) while RMB is held, emits rune charge progress,
## and releases into Heavy_ReleaseSlam on release. Letting go right as the charge peaks
## (stats.perfect_release_window) is a Perfect release. The Tank can trudge while charging.

var _elapsed: float = 0.0
var _loop_started: bool = false
var _max_ping_emitted: bool = false
var _aim_dir: Vector3 = Vector3.FORWARD


func enter(_context: Dictionary = {}) -> void:
	_elapsed = player.charge_head_start()
	_loop_started = false
	_max_ping_emitted = false
	_aim_dir = player.input_controller.get_aim_direction(player.movement.get_forward())

	player.movement.stop_horizontal()
	player.charge_progress_changed.emit(0.0)
	player.anim_controller.play_scaled_to_duration(
		player.charge_clip(&"Start"),
		player.stats.heavy_charge_start_duration,
		0.05,
		true
	)
	player.emit_vfx_event(&"heavy_charge_start", {"rune_color": Color.html("#66FFF0")})


func exit() -> void:
	player.on_charge_end()
	player.charge_progress_changed.emit(0.0)


func physics_update(delta: float) -> void:
	_elapsed += delta

	# Allow slow aim adjustment while charging.
	var aim := player.input_controller.get_aim_direction(_aim_dir, true)
	if aim.length_squared() > 0.0001:
		_aim_dir = aim
		player.movement.face_direction(_aim_dir, delta, 0.5)

	if not _loop_started and _elapsed >= player.stats.heavy_charge_start_duration:
		_loop_started = true
	if _loop_started:
		_update_charge_walk()

	var max_time := maxf(player.stats.heavy_max_charge_time, 0.1)
	var ratio := clampf(_elapsed / max_time, 0.0, 1.0)
	player.charge_progress_changed.emit(ratio)

	if not _max_ping_emitted and ratio >= 1.0:
		_max_ping_emitted = true
		player.emit_vfx_event(&"heavy_charge_max", {"rune_color": Color.html("#66FFF0")})

	player.on_charge(_elapsed, delta)

	# Dash cancel out of charge if needed.
	if player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return

	# Release into Timber-Breaker once RMB is released (after minimum start frame).
	if (not player.input_controller.is_action_held(&"attack_heavy") and _elapsed >= 0.08) or _elapsed >= player.charge_limit():
		state_machine.transition_to(&"Heavy_ReleaseSlam", {
			"charge_ratio": ratio,
			"aim_direction": _aim_dir,
			"perfect": _is_perfect_release(max_time),
		}, true)


func _is_perfect_release(max_time: float) -> bool:
	return _elapsed >= max_time and _elapsed <= max_time + player.stats.perfect_release_window


func _update_charge_walk() -> void:
	var move_dir := player.input_controller.get_move_direction()
	if move_dir.length_squared() > 0.001:
		player.movement.set_move_direction(move_dir, player.charge_walk())
		player.anim_controller.play(player.charge_clip(&"Walk"), 0.12)
	else:
		player.movement.stop_horizontal()
		player.anim_controller.play(player.charge_clip(&"Loop"), 0.12)
