class_name RoseSpecialTempestState
extends PlayerState
## Petal Tempest: a whirl the player can steer. Each turn cuts everyone around and plants a bud,
## projectiles are thrown back, and the last burst makes every bud in reach bloom at once.

const TICK_TIMES: Array[float] = [0.24, 0.38, 0.52, 0.66]
const TICK_DAMAGE := 0.35
const TICK_LENGTH := 0.07
const MOVE_SPEED := 0.75

var _elapsed: float = 0.0
var _tick: int = 0
var _burst: bool = false
var _tick_end: float = 0.0


func has_super_armor() -> bool:
	return _elapsed <= player.special_attack.hitbox_end_time


func is_final_burst() -> bool:
	return _burst


func enter(_context: Dictionary = {}) -> void:
	var attack := player.special_attack
	_elapsed = 0.0
	_tick = 0
	_burst = false
	player.start_special_cooldown()
	player.movement.stop_horizontal()
	player.anim_controller.play_scaled_to_duration(attack.animation_name, attack.total_duration, 0.05, true)
	player.emit_vfx_event(&"seismic_root_slam_windup", {})


func exit() -> void:
	player.deactivate_all_hitboxes()


func physics_update(delta: float) -> void:
	var attack := player.special_attack
	_elapsed += delta
	if player.radial_slam_hitbox.is_active() and _elapsed >= _tick_end:
		player.radial_slam_hitbox.deactivate()

	if _tick < TICK_TIMES.size() and _elapsed >= TICK_TIMES[_tick]:
		var hit := attack.build_hit_data(Vector3.ZERO, player, TICK_DAMAGE)
		hit.hit_strength = HitData.HitStrength.MID
		hit.can_break_armor = false
		hit.knockback_force = 0.5
		hit.hit_stop_duration = 0.0
		player.radial_slam_hitbox.activate(hit)
		_tick_end = _elapsed + TICK_LENGTH
		var reflected := ProjectileReflector.reflect_around(player, player.global_position, player.stats.projectile_reflect_radius)
		player.emit_vfx_event(&"rose_tempest_tick", {"index": _tick, "reflected": reflected})
		_tick += 1

	if not _burst and _elapsed >= attack.hitbox_start_time:
		_burst = true
		player.radial_slam_hitbox.activate(attack.build_hit_data(Vector3.ZERO, player, 1.0))
		_tick_end = attack.hitbox_end_time
		player.emit_vfx_event(&"seismic_root_slam_shockwave", {"origin": player.global_position})

	var move_dir := player.input_controller.get_move_direction()
	if _elapsed >= TICK_TIMES[0] and not _burst and move_dir.length_squared() > 0.001:
		player.movement.set_move_direction(move_dir, MOVE_SPEED)
	else:
		player.movement.stop_horizontal()

	if _elapsed >= attack.dash_cancel_window_start and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return
	if _elapsed >= attack.total_duration:
		state_machine.transition_to(&"Move_Run" if move_dir.length_squared() > 0.001 else &"Idle_Combat")
