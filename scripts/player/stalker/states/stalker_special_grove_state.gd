class_name StalkerSpecialGroveState
extends PlayerState
## Grove Burst: the spear twirls overhead and throws shots back, then goes into the ground and a ring of bamboo
## bursts out. The ring stays for a while and pushes enemies away.

const REFLECT_TIMES: Array[float] = [0.14, 0.26, 0.38, 0.50, 0.62]
const WALK_SPEED := 0.45

var _elapsed: float = 0.0
var _turn: int = 0
var _planted: bool = false


func has_super_armor() -> bool:
	return _elapsed <= player.special_attack.hitbox_end_time


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_turn = 0
	_planted = false
	player.start_special_cooldown()
	player.movement.stop_horizontal()
	player.anim_controller.play_scaled_to_duration(player.special_attack.animation_name, player.special_attack.total_duration, 0.05, true)
	player.emit_vfx_event(&"seismic_root_slam_windup", {})


func exit() -> void:
	player.deactivate_all_hitboxes()


func physics_update(delta: float) -> void:
	var attack := player.special_attack
	_elapsed += delta
	if _turn < REFLECT_TIMES.size() and _elapsed >= REFLECT_TIMES[_turn]:
		var reflected := ProjectileReflector.reflect_around(player, player.global_position, player.stats.projectile_reflect_radius)
		player.emit_vfx_event(&"stalker_twirl", {"index": _turn, "reflected": reflected})
		_turn += 1

	if not _planted and _elapsed >= attack.hitbox_start_time:
		_planted = true
		player.radial_slam_hitbox.activate(attack.build_hit_data(Vector3.ZERO, player, 1.0))
		var stalker := player as PlayerStalker
		stalker.grow_grove(player.global_position, stalker.take_joints())
		player.emit_vfx_event(&"seismic_root_slam_shockwave", {"origin": player.global_position})
	if player.radial_slam_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.radial_slam_hitbox.deactivate()

	var move_dir := player.input_controller.get_move_direction()
	if not _planted and move_dir.length_squared() > 0.001:
		player.movement.set_move_direction(move_dir, WALK_SPEED)
	else:
		player.movement.stop_horizontal()

	if _elapsed >= attack.dash_cancel_window_start and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return
	if _elapsed >= attack.total_duration:
		state_machine.transition_to(&"Move_Run" if move_dir.length_squared() > 0.001 else &"Idle_Combat")
