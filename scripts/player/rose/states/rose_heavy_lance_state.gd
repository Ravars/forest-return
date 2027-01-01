class_name RoseHeavyLanceState
extends PlayerState
## Rose Lance: a flying thrust that runs through every enemy in line and makes their buds bloom.
## A tap is a quick lunge; a full charge crosses half a room untouched.

const DASH_END := 0.30
const MIN_IFRAME_CHARGE := 0.35
## How fast the Hornet Thorn's lance jumps, and what each later strike is worth.
const HOP_SPEED := 26.0
const HOP_DAMAGE := 0.75
const HOP_OVERSHOOT := 1.1

var _elapsed: float = 0.0
var _charge: float = 0.0
var _perfect: bool = false
var _dir: Vector3 = Vector3.FORWARD
var _struck: bool = false
var _landed: bool = false
var _start: Vector3 = Vector3.ZERO
var _scale: float = 1.0
var _hops: int = 0 # jumps left
var _is_hop: bool = false
var _hop_time: float = 0.0
var _struck_enemies: Array[EnemyBase] = []


## How hard buds burst: weak on a tap, strongest on a perfect release.
func bloom_scale() -> float:
	return lerpf(0.75, 1.15, _charge) * (1.25 if _perfect else 1.0)


func enter(context: Dictionary = {}) -> void:
	var attack := player.heavy_attack
	_elapsed = 0.0
	_struck = false
	_landed = false
	_start = player.global_position
	_charge = clampf(float(context.get("charge_ratio", 0.0)), 0.0, 1.0)
	_perfect = bool(context.get("perfect", false))
	_dir = context.get("aim_direction", player.movement.get_forward())
	if _dir.length_squared() < 0.0001:
		_dir = player.movement.get_forward()
	_is_hop = context.has("hops")
	if not _is_hop:
		_dir = player.get_assisted_aim(_dir.normalized())
		_struck_enemies.clear()
		_hops = roundi(lerpf(1.0, PlayerRose.MOST_HOPS, _charge)) if player.root == WeaponRoots.HORNET_THORN else 0
	else:
		_hops = int(context["hops"])

	player.movement.snap_face_direction(_dir)
	player.fit_hitbox(attack)
	if _is_hop:
		# Comes to rest just behind the enemy it jumps through.
		var way := float(context["distance"]) + HOP_OVERSHOOT
		_hop_time = clampf(way / HOP_SPEED, 0.14, 0.32)
		player.movement.apply_impulse(_dir * 2.0 * way / _hop_time, 0.0, 2.0 * way / (_hop_time * _hop_time))
	elif not _is_whip():
		player.movement.apply_impulse(_dir * attack.forward_lunge_speed * lerpf(0.5, 1.0, _charge), 0.0, attack.lunge_friction)
	player.hurtbox.invulnerable = _is_hop or (_charge >= MIN_IFRAME_CHARGE and not _is_whip())
	(player as PlayerRose).set_ghosting(not _is_whip())
	player.anim_controller.play_scaled_to_duration(attack.animation_name, attack.total_duration, 0.03, true)
	player.emit_vfx_event(&"timber_breaker_release", {"charge_ratio": _charge, "perfect": _perfect})


func _is_whip() -> bool:
	return player.root == WeaponRoots.BRAMBLE_WHIP


## Notes whom the lance went through, so that it never turns back to them.
func note_struck(enemy: EnemyBase) -> void:
	if enemy != null and not enemy in _struck_enemies:
		_struck_enemies.append(enemy)


func _hop_on() -> bool:
	if _hops <= 0:
		return false
	var next := (player as PlayerRose).next_hop(_struck_enemies)
	if next == null:
		return false
	note_struck(next)
	var way := next.global_position - player.global_position
	way.y = 0.0
	state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": _charge, "aim_direction": way.normalized(), "hops": _hops - 1, "distance": way.length()}, true)
	return true


func exit() -> void:
	player.deactivate_all_hitboxes()
	player.hurtbox.invulnerable = false
	(player as PlayerRose).set_ghosting(false)
	player.movement.brake_impulse(player.stats.dash_end_brake_friction, 1.0)


func physics_update(delta: float) -> void:
	var attack := player.heavy_attack
	_elapsed += delta
	if not _struck and _elapsed >= attack.hitbox_start_time:
		_struck = true
		var scale := lerpf(1.0, player.stats.heavy_max_charge_damage_multiplier, _charge) * player.consume_counter()
		if _perfect:
			scale *= player.stats.perfect_release_damage_multiplier
		if _is_hop:
			scale *= HOP_DAMAGE
		_scale = scale
		player.maul_hitbox.activate(attack.build_hit_data(_dir, player, scale))
		if _is_whip():
			(player as PlayerRose).crack_whip(_charge, bloom_scale())
	if player.maul_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.deactivate_all_hitboxes()

	if not _landed and _elapsed >= (_hop_time if _is_hop else DASH_END):
		_landed = true
		if _hop_on():
			return
		player.hurtbox.invulnerable = false
		player.movement.brake_impulse(player.stats.dash_end_brake_friction, 1.5)
		player.emit_vfx_event(&"timber_breaker_impact", {"charge_ratio": _charge, "perfect": _perfect})
		if player.has_graft(PlayerRose.SECOND_LANCE):
			(player as PlayerRose).send_second_lance(player.global_position + _dir * PlayerRose.LANCE_AHEAD if _is_whip() else _start, attack.build_hit_data(_dir, player, _scale))

	if _elapsed >= attack.dash_cancel_window_start and player.can_dash() and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return
	if _elapsed >= attack.combo_chain_window_start and player.input_controller.consume_buffer(&"attack_light"):
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
		return
	if _elapsed >= attack.total_duration:
		var moving := player.input_controller.get_move_direction().length_squared() > 0.001
		state_machine.transition_to(&"Move_Run" if moving else &"Idle_Combat")
