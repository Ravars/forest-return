class_name StalkerHeavyVaultState
extends PlayerState
## Vault Strike: plants the spear, swings over everyone in the way and comes down point first.
## Charge sets how far it goes; an enemy ahead sets where it lands. Lit sap joints make the landing stronger.

const TAKE_OFF := 0.12
const SHORT_VAULT := 2.6
const LONG_VAULT := 6.4
## Where the stab lands, measured from the player.
const STRIKE_REACH := 1.45
const SHOCKWAVE_MIN_CHARGE := 0.6

var _elapsed: float = 0.0
var _charge: float = 0.0
var _perfect: bool = false
var _dir: Vector3 = Vector3.FORWARD
var _distance: float = 0.0
var _joints: int = 0
var _in_air: bool = false
var _landed: bool = false
var _from_pole: bool = false


func enter(context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_in_air = false
	_landed = false
	_charge = clampf(float(context.get("charge_ratio", 0.0)), 0.0, 1.0)
	_perfect = bool(context.get("perfect", false))
	_dir = context.get("aim_direction", player.movement.get_forward())
	if _dir.length_squared() < 0.0001:
		_dir = player.movement.get_forward()
	_dir = player.get_assisted_aim(_dir.normalized())
	var stalker := player as PlayerStalker
	_from_pole = stalker.take_pole()
	_joints = stalker.take_joints()
	_distance = lerpf(SHORT_VAULT, LONG_VAULT, _charge)
	var target := stalker.nearest_ahead(_dir, _distance + STRIKE_REACH, player.stats.aim_assist_half_angle)
	if target != null:
		_distance = clampf(target.global_position.distance_to(player.global_position) - STRIKE_REACH, 0.4, _distance)

	player.movement.stop_horizontal()
	player.movement.snap_face_direction(_dir)
	player.fit_hitbox(player.heavy_attack)
	player.anim_controller.play_scaled_to_duration(player.heavy_attack.animation_name, player.heavy_attack.total_duration, 0.03, true)
	player.emit_vfx_event(&"timber_breaker_release", {"charge_ratio": _charge, "perfect": _perfect})


func exit() -> void:
	player.deactivate_all_hitboxes()
	_touch_down()


func physics_update(delta: float) -> void:
	var attack := player.heavy_attack
	_elapsed += delta
	if not _in_air and not _landed and _elapsed >= TAKE_OFF:
		_in_air = true
		player.hurtbox.invulnerable = true
		player.set_ghosting(true)
		# Slows down to a stop exactly where and when the stab lands.
		var time := attack.hitbox_start_time - TAKE_OFF
		var speed := 2.0 * _distance / (time + delta)
		player.movement.apply_impulse(_dir * speed, 0.0, speed / time)

	if not _landed and _elapsed >= attack.hitbox_start_time:
		_landed = true
		_touch_down()
		_strike()
	if player.maul_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.deactivate_all_hitboxes()

	if _elapsed >= attack.dash_cancel_window_start and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return
	if _elapsed >= attack.combo_chain_window_start and player.input_controller.consume_buffer(&"attack_light"):
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
		return
	if _elapsed >= attack.total_duration:
		var moving := player.input_controller.get_move_direction().length_squared() > 0.001
		state_machine.transition_to(&"Move_Run" if moving else &"Idle_Combat")


func _touch_down() -> void:
	if not _in_air:
		return
	_in_air = false
	player.hurtbox.invulnerable = false
	player.set_ghosting(false)
	player.movement.brake_impulse(player.stats.dash_end_brake_friction, 0.5)


func _strike() -> void:
	var attack := player.heavy_attack
	var stalker := player as PlayerStalker
	var scale := lerpf(1.0, player.stats.heavy_max_charge_damage_multiplier, _charge) * player.consume_counter()
	scale *= 1.0 + stalker.joint_damage * _joints
	if _perfect:
		scale *= player.stats.perfect_release_damage_multiplier
	player.maul_hitbox.activate(attack.build_hit_data(_dir, player, scale))
	if _charge >= SHOCKWAVE_MIN_CHARGE:
		player.activate_shockwave(attack, _dir, scale * 0.4)
	player.emit_vfx_event(&"timber_breaker_impact", {"charge_ratio": _charge, "perfect": _perfect})
	# One vault plants, the next one uses it up.
	if not _from_pole:
		stalker.plant_pole(player.global_position + _dir * STRIKE_REACH)
	if _joints >= PlayerStalker.MAX_JOINTS:
		stalker.burst_bamboo(player.global_position + _dir * STRIKE_REACH)
