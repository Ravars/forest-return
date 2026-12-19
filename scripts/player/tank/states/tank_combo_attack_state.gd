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


func has_super_armor() -> bool:
	return _attack != null and _attack.has_super_armor


func enter(context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_hitbox_triggered = false
	_combo_index = int(context.get("combo_index", 0))
	_attack = context.get("attack_data", null) as PlayerAttackData
	if _attack == null:
		_attack = player.get_combo_attack(_combo_index)
	if _attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_attack_dir = player.input_controller.get_aim_direction(player.movement.get_forward())
	player.movement.snap_face_direction(_attack_dir)
	player.movement.stop_horizontal()
	if _attack.forward_lunge_speed > 0.0:
		player.movement.apply_impulse(_attack_dir * _attack.forward_lunge_speed, 0.0, _attack.lunge_friction)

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


func physics_update(delta: float) -> void:
	if _attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_elapsed += delta
	var active_hitbox := player.radial_slam_hitbox if _attack.use_radial_hitbox else player.maul_hitbox

	if not _hitbox_triggered and _elapsed >= _attack.hitbox_start_time and _elapsed < _attack.hitbox_end_time:
		_hitbox_triggered = true
		var hit_data := _attack.build_hit_data(_attack_dir, player, 1.0)
		active_hitbox.activate(hit_data)
		player.emit_vfx_event(&"combo_swing_active", {"attack_name": _attack.attack_name})

	if active_hitbox.is_active() and _elapsed >= _attack.hitbox_end_time:
		active_hitbox.deactivate()

	# Dash-cancel recovery window (especially rewarding after Combo 3 Earthshatter!).
	if _elapsed >= _attack.dash_cancel_window_start:
		if player.input_controller.consume_buffer(&"dash") and player.can_dash():
			state_machine.transition_to(&"Dash_RootStep")
			return

	# Buffered combo chain into next hit.
	if _elapsed >= _attack.combo_chain_window_start:
		var next_attack := player.get_combo_attack(_combo_index + 1)
		if next_attack != null and player.input_controller.consume_buffer(&"attack_light"):
			state_machine.transition_to(&"Combo_Attack", {
				"combo_index": _combo_index + 1,
				"attack_data": next_attack,
			}, true)
			return

	if _elapsed >= _attack.total_duration:
		if player.input_controller.get_move_direction().length_squared() > 0.001:
			state_machine.transition_to(&"Move_Run")
		else:
			state_machine.transition_to(&"Idle_Combat")
