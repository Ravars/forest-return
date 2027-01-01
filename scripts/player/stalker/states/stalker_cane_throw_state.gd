class_name StalkerCaneThrowState
extends PlayerState
## The Split Cane's heavy attack. First one cane flies out; the charge sets how far. Pressed again, the Stalker leaps to
## where it is stuck, through everyone in between, and tears it out with both canes swinging. Lit joints go into that.

const THROW_TIME := 0.42
const RELEASE := 0.12
const THROW_FREE := 0.24
const SHORT_THROW := 4.5
const LONG_THROW := 11.0
const AIM_ANGLE := 32.0
const LEAP_SPEED := 25.0
const SHORTEST_LEAP := 0.16
## The Stalker comes down this far from the robot, or from a cane in the ground.
const KEEP := 0.6
const STRANDED := 1.3

enum Part { THROW, LEAP, TEAR }

var _part: Part = Part.THROW
var _elapsed: float = 0.0
var _charge: float = 0.0
var _perfect: bool = false
var _dir: Vector3 = Vector3.FORWARD
var _did: bool = false
var _from_pole: bool = false
var _leap_time: float = 0.0
var _stalker: PlayerStalker = null


func has_super_armor() -> bool:
	return _part == Part.TEAR and not _did


func enter(context: Dictionary = {}) -> void:
	_stalker = player as PlayerStalker
	_charge = clampf(float(context.get("charge_ratio", 0.0)), 0.0, 1.0)
	_perfect = bool(context.get("perfect", false))
	_dir = context.get("aim_direction", player.movement.get_forward())
	_dir = _dir.normalized() if _dir.length_squared() > 0.0001 else player.movement.get_forward()
	if _stalker.can_leap():
		_leap()
	else:
		_throw()


func exit() -> void:
	player.deactivate_all_hitboxes()
	player.rest_hitbox()
	if _part == Part.LEAP:
		_touch_down()


func _begin(part: Part) -> void:
	_part = part
	_elapsed = 0.0
	_did = false


func _throw() -> void:
	_begin(Part.THROW)
	_stalker.call_cane(true)
	_from_pole = _stalker.take_pole()
	var target := _stalker.nearest_ahead(_dir, lerpf(SHORT_THROW, LONG_THROW, _charge) + 0.5, AIM_ANGLE)
	if target != null and player.global_position.distance_to(target.global_position) > 0.1:
		_dir = (target.global_position - player.global_position) * Vector3(1, 0, 1)
		_dir = _dir.normalized()
	player.movement.stop_horizontal()
	player.movement.snap_face_direction(_dir)
	player.anim_controller.play_scaled_to_duration(&"Heavy_Throw", THROW_TIME, 0.03, true)


func _leap() -> void:
	_begin(Part.LEAP)
	var way := _stalker.cane.global_position - player.global_position
	way.y = 0.0
	_leap_time = clampf(way.length() / LEAP_SPEED, SHORTEST_LEAP, 0.6)
	player.hurtbox.invulnerable = true
	player.set_ghosting(true)
	player.anim_controller.play_scaled_to_duration(&"Heavy_Leap", _leap_time + 0.04, 0.03, true)
	player.emit_vfx_event(&"cane_leap", {"time": _leap_time})


func _touch_down() -> void:
	player.hurtbox.invulnerable = false
	player.set_ghosting(false)
	player.movement.brake_impulse(player.stats.dash_end_brake_friction, 0.5)


func physics_update(delta: float) -> void:
	_elapsed += delta
	match _part:
		Part.THROW: _update_throw()
		Part.LEAP: _update_leap()
		Part.TEAR: _update_tear()


func _update_throw() -> void:
	if not _did and _elapsed >= RELEASE:
		_did = true
		var throw := _stalker.extra_attack(&"cane_throw")
		var scale := lerpf(1.0, player.stats.heavy_max_charge_damage_multiplier, _charge) * player.consume_counter()
		_stalker.throw_cane(throw.build_hit_data(_dir, player, scale), _dir, lerpf(SHORT_THROW, LONG_THROW, _charge), _charge, _perfect)
		_stalker.cane.from_pole = _from_pole
		player.emit_vfx_event(&"cane_thrown", {"perfect": _perfect})
	if not _did:
		return
	if player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
	elif player.input_controller.consume_buffer(&"attack_heavy"):
		if _stalker.can_leap():
			_leap()
		else:
			state_machine.transition_to(&"Heavy_Charge")
	elif _elapsed >= THROW_FREE and player.input_controller.consume_buffer(&"attack_light"):
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	elif _elapsed >= THROW_TIME:
		_finish()


func _update_leap() -> void:
	# The robot may walk on, so the leap follows the cane. Hit by then or called back, there is nothing to tear out.
	var way := Vector3.ZERO
	var keep := KEEP
	if _stalker.can_leap():
		way = _stalker.cane.global_position - player.global_position
		if is_instance_valid(_stalker.cane.host):
			way = _stalker.cane.host.global_position - player.global_position
			keep += PlayerStalker._half_width(_stalker.cane.host.hurtbox)
		way.y = 0.0
	if way.length() > 0.05:
		_dir = way.normalized()
		player.movement.snap_face_direction(_dir)
	var left := way.length() - keep
	if left > 0.05 and _elapsed < _leap_time + 0.12:
		player.movement.apply_impulse(_dir * minf(LEAP_SPEED, left / maxf(player.get_physics_process_delta_time(), 0.001)), 0.0, 1.0)
		return
	player.movement.halt_immediately()
	_touch_down()
	if left > STRANDED: # a wall or a hole was in the way
		_stalker.call_cane(false)
	_tear()


func _tear() -> void:
	_begin(Part.TEAR)
	_from_pole = _stalker.is_cane_out() and _stalker.cane.from_pole
	player.fit_hitbox(player.heavy_attack)
	player.anim_controller.play_scaled_to_duration(player.heavy_attack.animation_name, player.heavy_attack.total_duration, 0.03, true)
	player.emit_vfx_event(&"timber_breaker_release", {})


func _update_tear() -> void:
	var attack := player.heavy_attack
	if not _did and _elapsed >= attack.hitbox_start_time:
		_did = true
		_strike()
	if player.maul_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.deactivate_all_hitboxes()
	if not _did:
		return
	if _elapsed >= attack.dash_cancel_window_start and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
	elif _elapsed >= attack.combo_chain_window_start and player.input_controller.consume_buffer(&"attack_light"):
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	elif _elapsed >= attack.total_duration:
		_finish()


func _strike() -> void:
	var attack := player.heavy_attack
	var joints := _stalker.take_joints()
	var at := player.global_position + _dir * 1.2
	var scale := player.consume_counter() * (1.0 + _stalker.joint_damage * joints)
	var tore := _stalker.can_leap()
	if tore:
		scale *= lerpf(1.0, player.stats.heavy_max_charge_damage_multiplier, _stalker.cane.charge)
		if _stalker.cane.is_perfect:
			scale *= player.stats.perfect_release_damage_multiplier
		at = _stalker.cane.global_position
		_stalker.call_cane(true)
	else:
		scale *= 0.6
	player.maul_hitbox.activate(attack.build_hit_data(_dir, player, scale))
	player.emit_vfx_event(&"cane_torn_out", {"position": Vector3(at.x, player.global_position.y, at.z), "joints": joints, "tore": tore})
	if not _from_pole:
		_stalker.plant_pole(player.global_position + _dir)
	if joints >= PlayerStalker.MAX_JOINTS:
		_stalker.burst_bamboo(Vector3(at.x, player.global_position.y, at.z))


func _finish() -> void:
	var moving := player.input_controller.get_move_direction().length_squared() > 0.001
	state_machine.transition_to(&"Move_Run" if moving else &"Idle_Combat")
