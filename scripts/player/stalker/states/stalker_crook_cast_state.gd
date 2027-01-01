class_name StalkerCrookCastState
extends PlayerState
## The Crook's heavy attack: it flies out on a vine, as far as the charge allows, and hooks the first robot. That one is
## hauled in, swung once around overhead and hurled at whoever the player aims at. What is too heavy or stands rooted
## pulls the Stalker over instead, who comes down on it with the staff. Lit joints make either stronger.

enum Part { CAST, MISS, HAUL, SWING, HURL, REEL, SMASH }

const CAST_TIME := 0.40
const RELEASE := 0.13
const SHORT_CAST := 5.0
const LONG_CAST := 11.0
const AIM_ANGLE := 32.0
const LINE_SPEED := 34.0
const WIDTH := 0.5
const HAUL_SPEED := 24.0
const HOLD := 1.9
const SWING_TIME := 0.50
const SWING_HEIGHT := 1.7
## How far the body has turned after which part of the swing, as the clip has it.
const TURNS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.18, 30.0), Vector2(0.86, -320.0), Vector2(1.0, -360.0)]
const HURL_TIME := 0.46
const HURL_AT := 0.10
const HURL_REACH := 8.0
const HURL_AIM := 30.0
const REEL_SPEED := 26.0
const REEL_KEEP := 1.0
const MISS_TIME := 0.34

var _part: Part = Part.CAST
var _elapsed: float = 0.0
var _charge: float = 0.0
var _perfect: bool = false
var _dir: Vector3 = Vector3.FORWARD
var _did: bool = false
var _from_pole: bool = false
var _left: float = 0.0
var _length: float = 0.0
var _hook: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _line: CrookLine = null
var _held: HeldRobot = null
var _target: EnemyBase = null
var _stalker: PlayerStalker = null


func has_super_armor() -> bool:
	return _part == Part.HAUL or _part == Part.SWING or (_part in [Part.HURL, Part.SMASH] and not _did)


func enter(context: Dictionary = {}) -> void:
	_stalker = player as PlayerStalker
	_charge = clampf(float(context.get("charge_ratio", 0.0)), 0.0, 1.0)
	_perfect = bool(context.get("perfect", false))
	_target = null
	_dir = context.get("aim_direction", player.movement.get_forward())
	_dir = _dir.normalized() if _dir.length_squared() > 0.0001 else player.movement.get_forward()
	_left = lerpf(SHORT_CAST, LONG_CAST, _charge)
	_dir = _aimed_at(_stalker.nearest_ahead(_dir, _left + 0.5, AIM_ANGLE), _dir)
	_from_pole = _stalker.take_pole()
	player.movement.stop_horizontal()
	player.movement.snap_face_direction(_dir)
	_begin(Part.CAST, &"Heavy_Cast", CAST_TIME)


func exit() -> void:
	player.deactivate_all_hitboxes()
	player.rest_hitbox()
	_let_go()
	if _part == Part.REEL:
		_touch_down()


func _begin(part: Part, clip: StringName, time: float) -> void:
	_part = part
	_elapsed = 0.0
	_did = false
	_length = time
	player.anim_controller.play_scaled_to_duration(clip, time, 0.03, true)


## Hit, killed or done: nothing stays behind in the air.
func _let_go() -> void:
	if is_instance_valid(_held):
		_held.drop()
	_held = null
	if is_instance_valid(_line):
		_line.queue_free()
	_line = null


func _aimed_at(enemy: EnemyBase, otherwise: Vector3) -> Vector3:
	if enemy == null:
		return otherwise
	var way := (enemy.global_position - player.global_position) * Vector3(1, 0, 1)
	return way.normalized() if way.length() > 0.05 else otherwise


func physics_update(delta: float) -> void:
	_elapsed += delta
	match _part:
		Part.CAST: _update_cast(delta)
		Part.MISS: _update_miss()
		Part.HAUL: _update_haul()
		Part.SWING: _update_swing(delta)
		Part.HURL: _update_hurl()
		Part.REEL: _update_reel()
		Part.SMASH: _update_smash()


func _update_cast(delta: float) -> void:
	if _elapsed < RELEASE:
		return
	if _line == null:
		_line = CrookLine.cast(_stalker)
		_hook = player.global_position + Vector3.UP * 1.0 + _dir * 0.5
		_left = _stalker.free_way(_dir, _left)
		player.emit_vfx_event(&"timber_breaker_release", {"charge_ratio": _charge, "perfect": _perfect})
	var step := minf(LINE_SPEED * delta, _left)
	var enemy := _stalker.first_in_way(_hook, _dir, step, WIDTH)
	if enemy == null:
		_hook += _dir * step
		_left -= step
		_line.draw(_hook)
		if _left <= 0.0:
			_begin(Part.MISS, &"Heavy_Haul", MISS_TIME)
		return
	_target = enemy
	_hook = enemy.global_position + Vector3.UP * 0.9
	_line.draw(_hook)
	var hit := player.heavy_attack.build_hit_data(_dir, player, 0.0)
	if CombatDelivery.is_stopped_by_barrier(get_tree(), player, enemy.hurtbox, hit):
		_begin(Part.MISS, &"Heavy_Haul", MISS_TIME)
		return
	player.emit_vfx_event(&"crook_hooked", {"position": _hook})
	if HeldRobot.can_lift(enemy):
		_held = HeldRobot.take(_stalker, enemy, hit)
		_from = enemy.global_position
		_begin(Part.HAUL, &"Heavy_Haul", clampf(_from.distance_to(player.global_position) / HAUL_SPEED, 0.12, 0.34))
	else:
		_from = player.global_position
		player.hurtbox.invulnerable = true
		player.set_ghosting(true)
		_begin(Part.REEL, &"Heavy_Reel", clampf(_flat(enemy) / REEL_SPEED, 0.14, 0.5))


func _update_miss() -> void:
	_line.draw(_hook.lerp(_line.hand() + _dir * 1.4, smoothstep(0.0, _length * 0.85, _elapsed)))
	if _elapsed >= _length * 0.6 and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
	elif _elapsed >= _length:
		_finish()


## False when the robot is gone: then the move is over.
func _still_held() -> bool:
	if is_instance_valid(_held) and is_instance_valid(_held.enemy) and not _held.enemy.health.is_dead:
		return true
	_held = null
	_finish()
	return false


func _update_haul() -> void:
	if not _still_held():
		return
	var t := minf(_elapsed / _length, 1.0)
	var to := player.global_position + _dir * _hold_radius(_dir)
	_held.move(_from.lerp(to, t * t) + Vector3.UP * sin(PI * t) * 0.5)
	_line.draw(_held.enemy.global_position + Vector3.UP * 0.9)
	if t >= 1.0:
		_begin(Part.SWING, &"Heavy_Swing", SWING_TIME)
		player.emit_vfx_event(&"crook_swing", {"time": SWING_TIME})


func _hold_radius(direction: Vector3) -> float:
	return maxf(_stalker.free_way(direction, HOLD + 0.5) - 0.5, 0.5)


func _update_swing(delta: float) -> void:
	if not _still_held():
		return
	var aim := player.input_controller.get_aim_direction(_dir, true)
	var t := minf(_elapsed / _length, 1.0)
	var turn := 0.0
	for i in TURNS.size() - 1:
		if t >= TURNS[i].x:
			turn = remap(t, TURNS[i].x, TURNS[i + 1].x, TURNS[i].y, TURNS[i + 1].y)
	if aim.length_squared() > 0.0001:
		_dir = _dir.slerp(aim.normalized(), 1.0 - exp(-9.0 * delta)) if _dir.dot(aim) > -0.98 else _dir.rotated(Vector3.UP, 0.1)
		_dir = (_dir * Vector3(1, 0, 1)).normalized()
		player.movement.snap_face_direction(_dir)
	var side := _dir.rotated(Vector3.UP, deg_to_rad(turn))
	_held.move(player.global_position + side * _hold_radius(side) + Vector3.UP * SWING_HEIGHT * smoothstep(0.0, 0.25, t))
	_line.draw(_held.enemy.global_position + Vector3.UP * 0.7)
	if t >= 1.0:
		_dir = _aimed_at(_stalker.nearest_ahead(_dir, HURL_REACH + 1.0, HURL_AIM), _dir)
		player.movement.snap_face_direction(_dir)
		_begin(Part.HURL, &"Heavy_Hurl", HURL_TIME)


func _update_hurl() -> void:
	if not _did:
		if not _still_held():
			return
		var t := _elapsed / HURL_AT
		_held.move(player.global_position + _dir * HOLD * clampf(t * 1.2 - 0.4, -0.3, 0.8) + Vector3.UP * (SWING_HEIGHT + 0.3))
		_line.draw(_held.enemy.global_position + Vector3.UP * 0.7)
		if _elapsed < HURL_AT:
			return
		_did = true
		var target := _stalker.nearest_ahead(_dir, HURL_REACH + 1.0, HURL_AIM)
		var far := HURL_REACH if target == null else minf(_flat(target) + 0.2, HURL_REACH)
		_held.hurl(player.heavy_attack.build_hit_data(_dir, player, _take_strength()), _stalker.landing_spot(_dir, far))
		_held = null
		_let_go()
		player.emit_vfx_event(&"crook_hurl", {})
		_plant()
		return
	_recover(0.22, 0.28)


func _update_reel() -> void:
	var is_there := is_instance_valid(_target) and not _target.health.is_dead
	var left := 0.0
	if is_there:
		_dir = _aimed_at(_target, _dir)
		player.movement.snap_face_direction(_dir)
		left = _flat(_target) - PlayerStalker._half_width(_target.hurtbox) - REEL_KEEP
		_line.draw(_target.global_position + Vector3.UP * 0.9)
	if left > 0.05 and _elapsed < _length + 0.12:
		player.movement.apply_impulse(_dir * minf(REEL_SPEED, left / maxf(player.get_physics_process_delta_time(), 0.001)), 0.0, 1.0)
		return
	player.movement.halt_immediately()
	_touch_down()
	_let_go()
	player.fit_hitbox(player.heavy_attack)
	_begin(Part.SMASH, player.heavy_attack.animation_name, player.heavy_attack.total_duration)
	player.emit_vfx_event(&"crook_falls", {})


func _update_smash() -> void:
	var attack := player.heavy_attack
	if not _did and _elapsed >= attack.hitbox_start_time:
		_did = true
		player.maul_hitbox.activate(attack.build_hit_data(_dir, player, _take_strength()))
		player.emit_vfx_event(&"crook_smash", {})
		_plant()
	if player.maul_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.deactivate_all_hitboxes()
	if _did:
		_recover(attack.dash_cancel_window_start, attack.combo_chain_window_start)


## One blow plants a pole, the next one uses it up.
func _plant() -> void:
	if not _from_pole:
		_stalker.plant_pole(player.global_position + _dir)


## What the charge, the joints and a good release make of the blow. Uses them up.
func _take_strength() -> float:
	var joints := _stalker.take_joints()
	var strength := lerpf(1.0, player.stats.heavy_max_charge_damage_multiplier, _charge) * player.consume_counter() * (1.0 + _stalker.joint_damage * joints)
	return strength * (player.stats.perfect_release_damage_multiplier if _perfect else 1.0)


func _flat(enemy: EnemyBase) -> float:
	var way := enemy.global_position - player.global_position
	return Vector2(way.x, way.z).length()


func _touch_down() -> void:
	player.hurtbox.invulnerable = false
	player.set_ghosting(false)
	player.movement.brake_impulse(player.stats.dash_end_brake_friction, 0.5)


func _recover(dash_from: float, swing_from: float) -> void:
	if _elapsed >= dash_from and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
	elif _elapsed >= swing_from and player.input_controller.consume_buffer(&"attack_light"):
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	elif _elapsed >= _length:
		_finish()


func _finish() -> void:
	var moving := player.input_controller.get_move_direction().length_squared() > 0.001
	state_machine.transition_to(&"Move_Run" if moving else &"Idle_Combat")
