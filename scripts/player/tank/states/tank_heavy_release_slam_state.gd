class_name TankHeavyReleaseSlamState
extends PlayerState
## Timber-Breaker release slam.
## Super-armor during active slam frames, highest Armor-Break & Glass-Shatter impact
## (cracks Scrap-Isopod shell mid-roll, shatters Mulch-Spitter glass dome!).

var _elapsed: float = 0.0
var _charge_ratio: float = 0.0
var _attack_dir: Vector3 = Vector3.FORWARD
var _hitbox_triggered: bool = false
var _perfect: bool = false

## From this charge onwards the slam also sends a shockwave along the ground.
const SHOCKWAVE_MIN_CHARGE := 0.6


func has_super_armor() -> bool:
	var attack := player.heavy_attack
	if attack == null or not attack.has_super_armor:
		return false
	return _elapsed <= attack.hitbox_end_time + 0.05


func enter(context: Dictionary = {}) -> void:
	var attack := player.heavy_attack
	if attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_elapsed = 0.0
	_hitbox_triggered = false
	_charge_ratio = clampf(float(context.get("charge_ratio", 0.0)), 0.0, 1.0)
	_attack_dir = context.get("aim_direction", player.movement.get_forward())
	if _attack_dir.length_squared() < 0.0001:
		_attack_dir = player.movement.get_forward()
	_attack_dir = player.get_assisted_aim(_attack_dir.normalized())
	_perfect = bool(context.get("perfect", false))

	player.movement.snap_face_direction(_attack_dir)
	player.fit_hitbox(attack)
	player.movement.apply_impulse(_attack_dir * attack.forward_lunge_speed, 0.0, attack.lunge_friction)
	player.anim_controller.play_scaled_to_duration(
		attack.animation_name,
		attack.total_duration,
		0.03,
		true
	)
	player.emit_vfx_event(&"timber_breaker_release", {
		"charge_ratio": _charge_ratio,
		"perfect": _perfect,
		"color": Color.html("#66FFF0"),
	})


func exit() -> void:
	player.deactivate_all_hitboxes()


func physics_update(delta: float) -> void:
	var attack := player.heavy_attack
	if attack == null:
		state_machine.transition_to(&"Idle_Combat")
		return

	_elapsed += delta
	if not _hitbox_triggered and _elapsed >= attack.hitbox_start_time and _elapsed < attack.hitbox_end_time:
		_hitbox_triggered = true
		var dmg_scale := lerpf(1.0, player.stats.heavy_max_charge_damage_multiplier, _charge_ratio) * player.consume_counter() * player.heavy_bonus()
		if _perfect:
			dmg_scale *= player.stats.perfect_release_damage_multiplier
		var hit_data := attack.build_hit_data(_attack_dir, player, dmg_scale)
		hit_data.is_fully_charged = (_charge_ratio >= 0.95 or _perfect)
		if hit_data.is_fully_charged and HubGarden.weapon_level(PlayerForms.TANK) >= HubGarden.WEAPON_MAX_LEVEL:
			_trigger_level3_aftershock(attack, _attack_dir, dmg_scale * 0.35)
		if player.has_graft(PlayerTank.FLUNG_MAUL):
			(player as PlayerTank).fling_maul(_attack_dir, _charge_ratio, hit_data)
			return
		player.maul_hitbox.activate(hit_data)
		if _charge_ratio >= SHOCKWAVE_MIN_CHARGE:
			player.activate_shockwave(attack, _attack_dir, dmg_scale * 0.5)
		player.emit_vfx_event(&"timber_breaker_impact", {
			"charge_ratio": _charge_ratio,
			"perfect": _perfect,
			"rune_color": Color.html("#66FFF0"),
			"sap_color": Color.html("#4DFF33"),
		})

	if player.maul_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		player.deactivate_all_hitboxes()

	if _elapsed >= attack.dash_cancel_window_start:
		if player.can_dash() and player.input_controller.consume_buffer(&"dash"):
			state_machine.transition_to(&"Dash_RootStep")
			return

	if _elapsed >= attack.total_duration:
		if player.input_controller.get_move_direction().length_squared() > 0.001:
			state_machine.transition_to(&"Move_Run")
		else:
			state_machine.transition_to(&"Idle_Combat")


func _trigger_level3_aftershock(attack: PlayerAttackData, dir: Vector3, dmg_scale: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	var host := player.get_parent()
	var origin := player.global_position
	var owner_player := player
	var tw := owner_player.create_tween()
	tw.tween_interval(0.22)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(owner_player) or not owner_player.is_inside_tree():
			return
		owner_player.activate_shockwave(attack, dir, dmg_scale)
		if is_instance_valid(host):
			SharedFx.shockwave(host, origin + dir * 1.4, 2.2, Color.html("#66FFF0"), 0.35))
