class_name TankComboAttackState
extends PlayerState
## Data-driven melee swing state for Combo 1 (Cleave), Combo 2 (Reverse),
## Combo 3 (Earthshatter), and DashAttack (Ramming Uppercut).
## Supports buffered combo chaining and Root-Step dash-canceling.

var _attack: PlayerAttackData = null
var _combo_index: int = 0
var _elapsed: float = 0.0
var _attack_dir: Vector3 = Vector3.FORWARD
var _hitbox_triggered: bool = false
var _is_dash_attack: bool = false
var _hits_left: int = 0
var _next_hit_time: float = 0.0
var _hit_data: HitData = null
var _damage_scale: float = 1.0
var _countered: bool = false

## Holding a direction lets the player walk out of the last part of a swing's recovery.
const MOVE_CANCEL_FRACTION := 0.80


func is_dash_attack() -> bool:
	return _is_dash_attack


func has_super_armor() -> bool:
	return _attack != null and _attack.has_super_armor


func enter(context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_hitbox_triggered = false
	_hits_left = 0
	_combo_index = int(context.get("combo_index", 0))
	_attack = context.get("attack_data", null) as PlayerAttackData
	if _attack == null:
		_attack = player.get_combo_attack(_combo_index)
	if _attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_is_dash_attack = _attack == player.dash_attack
	_attack_dir = player.get_assisted_aim(player.input_controller.get_aim_direction(player.movement.get_forward()))
	player.movement.snap_face_direction(_attack_dir)
	player.movement.stop_horizontal()
	player.fit_hitbox(_attack)
	player.on_swing(true)
	var lunge := player.lunge_speed(_attack, _attack_dir)
	if lunge > 0.0:
		player.movement.apply_impulse(_attack_dir * lunge, 0.0, _attack.lunge_friction)

	player.anim_controller.play_scaled_to_duration(
		_attack.animation_name,
		_attack.total_duration,
		0.04,
		true
	)
	player.emit_vfx_event(&"combo_swing_start", {
		"attack_name": _attack.attack_name,
		"combo_index": _combo_index,
		"color": Color.html("#E8A848"),
	})


func exit() -> void:
	player.deactivate_all_hitboxes()
	player.rest_hitbox()
	player.on_swing(false)


func physics_update(delta: float) -> void:
	if _attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_elapsed += delta
	var active_hitbox := player.radial_slam_hitbox if _attack.use_radial_hitbox else player.maul_hitbox

	if not _hitbox_triggered and _elapsed >= _attack.hitbox_start_time and _elapsed < _attack.hitbox_end_time:
		_hitbox_triggered = true
		_countered = player.has_counter_ready()
		_damage_scale = player.consume_counter()
		_hit_data = _attack.build_hit_data(_attack_dir, player, _damage_scale)
		_hit_data.can_break_armor = _hit_data.can_break_armor or _countered
		_hits_left = _attack.hit_count
		_next_hit_time = _elapsed
	if _hits_left > 0 and _elapsed >= _next_hit_time:
		_strike(active_hitbox)

	if active_hitbox.is_active() and _elapsed >= _attack.hitbox_end_time:
		player.deactivate_all_hitboxes()

	# A dash leaves the recovery (especially rewarding after Combo 3 Earthshatter!) and also the
	# windup: until the weapon comes down, the player may still change their mind.
	if _elapsed >= _attack.dash_cancel_window_start or not _hitbox_triggered:
		if player.can_dash() and player.input_controller.consume_buffer(&"dash"):
			state_machine.transition_to(&"Dash_RootStep")
			return

	# Buffered combo chain into next hit.
	if _elapsed >= _attack.combo_chain_window_start:
		var next_attack := player.get_combo_attack(_combo_index + 1)
		if next_attack != null and (player.input_controller.consume_buffer(&"attack_light") or player.input_controller.wants_repeat_attack()):
			state_machine.transition_to(&"Combo_Attack", {
				"combo_index": _combo_index + 1,
				"attack_data": next_attack,
			}, true)
			return
		# Any swing can also roll straight into a charged Timber-Breaker or the Root-Slam.
		if player.can_use_special() and player.input_controller.consume_buffer(&"special"):
			state_machine.transition_to(&"Special_RootSlam")
			return
		if player.input_controller.consume_buffer(&"attack_heavy") and player.heavy_attack != null:
			state_machine.transition_to(&"Heavy_Charge")
			return

	var walking_out := _elapsed >= _attack.total_duration * MOVE_CANCEL_FRACTION \
		and player.input_controller.get_move_direction().length_squared() > 0.001 \
		and not player.input_controller.is_buffered(&"attack_light") \
		and not player.input_controller.wants_repeat_attack()
	if _elapsed >= _attack.total_duration or walking_out:
		if player.input_controller.get_move_direction().length_squared() > 0.001:
			state_machine.transition_to(&"Move_Run")
		else:
			state_machine.transition_to(&"Idle_Combat")


func _strike(active_hitbox: Hitbox3D) -> void:
	_hits_left -= 1
	_next_hit_time += _attack.multi_hit_interval
	active_hitbox.activate(_hit_data)
	if _is_finisher() and _hits_left == 0:
		player.activate_shockwave(_attack, _attack_dir, _damage_scale * 0.5)
		player.on_finisher(_attack_dir)
	player.emit_vfx_event(&"combo_swing_active", {
		"attack_name": _attack.attack_name,
		"countered": _countered,
		"hit_index": _attack.hit_count - _hits_left - 1,
	})


func _is_finisher() -> bool:
	return not _is_dash_attack and player.is_finisher(_attack)
