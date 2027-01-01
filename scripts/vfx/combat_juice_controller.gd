class_name CombatJuiceController
extends Node
## Turns the Tank's combat events into feedback: effects (TankFx), sound, hit-stop,
## squash & stretch and camera shake. Lasting glow lives in TankAuraController.
## GL-Compatibility safe: CPU particles and unshaded shaders only.

@export var player_path: NodePath
@export var enable_hit_stop: bool = true
@export var enable_camera_shake: bool = true
@export var enable_squash_stretch: bool = true
@export var enable_sfx: bool = true
@export var hit_stop_time_scale: float = 0.03

const SFX_DASH := preload("res://assets/audio/player/tank/tank_dash_rootstep.wav")
const SFX_DASH_RECOVER := preload("res://assets/audio/player/tank/tank_dash_recover.wav")
const SFX_IDLE_CREAK := preload("res://assets/audio/player/tank/tank_idle_creak.wav")
const SFX_COMBO1 := preload("res://assets/audio/player/tank/tank_combo1_cleave.wav")
const SFX_COMBO2 := preload("res://assets/audio/player/tank/tank_combo2_reverse.wav")
const SFX_COMBO3_WINDUP := preload("res://assets/audio/player/tank/tank_combo3_windup.wav")
const SFX_COMBO3_SLAM := preload("res://assets/audio/player/tank/tank_combo3_slam.wav")
const SFX_UPPERCUT := preload("res://assets/audio/player/tank/tank_dash_uppercut.wav")
const SFX_CHARGE_READY := preload("res://assets/audio/player/tank/tank_heavy_charge_ready.wav")
const SFX_HEAVY_SLAM := preload("res://assets/audio/player/tank/tank_heavy_release_slam.wav")
const SFX_SPECIAL_WINDUP := preload("res://assets/audio/player/tank/tank_special_windup.wav")
const SFX_ROOT_SLAM := preload("res://assets/audio/player/tank/tank_special_rootslam.wav")
const SFX_HIT_LIGHT := preload("res://assets/audio/player/tank/tank_hit_light.wav")
const SFX_HIT_HEAVY := preload("res://assets/audio/player/tank/tank_hit_heavy.wav")
const SFX_IMPACT_LIGHT := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const SFX_IMPACT_MID := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const SFX_IMPACT_HEAVY := preload("res://assets/audio/shared/shared_maul_impact_heavy.wav")
const SFX_HITSTOP_SUBTHUD := preload("res://assets/audio/shared/shared_hitstop_subthud.wav")
const SFX_ARMOR_DEFLECT := preload("res://assets/audio/shared/shared_armor_deflect.wav")
const SFX_PLAYER_SPAWN := preload("res://assets/audio/shared/shared_player_spawn.wav")
const SFX_REBIRTH_RISE := preload("res://assets/audio/player/tank/tank_rebirth_rise.wav")
const SFX_FOOTSTEP := preload("res://assets/audio/player/tank/tank_footstep_wood.wav")
const SFX_CHARGE_LOOP := preload("res://assets/audio/player/tank/tank_heavy_charge_loop.wav")

## A swing's crescent is drawn slightly before the hit so it peaks on contact.
const SLAM_TRAIL_LEAD := 0.08
const SLOW_MOTION_SCALE := 0.35
## Distance from the Tank to the maul head at the bottom of an overhead slam.
const SLAM_REACH := 1.65

var _player: PlayerBase = null
var _hit_stop_until_msec: int = 0
var _hit_stop_active: bool = false
var _aura: TankAuraController = null
var _charge_ready_played: bool = false
var _base_visuals_scale: Vector3 = Vector3.ONE
var _squash_tween: Tween = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _charge_loop_player: AudioStreamPlayer = null
var _footstep_timer: float = 0.0
var _footstep_interval: float = 0.36
var _prev_state_name: StringName = &""
var _idle_creak_timer: float = 6.0


func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerBase
	if _player == null and get_parent() is PlayerBase:
		_player = get_parent() as PlayerBase
	if _player == null:
		return

	if _player.visuals != null:
		_base_visuals_scale = _player.visuals.scale

	if not _player.combat_vfx_event.is_connected(_on_vfx_event):
		_player.combat_vfx_event.connect(_on_vfx_event)
	if not _player.hit_stop_requested.is_connected(_on_hit_stop_requested):
		_player.hit_stop_requested.connect(_on_hit_stop_requested)
	if not _player.charge_progress_changed.is_connected(_on_charge_progress_changed):
		_player.charge_progress_changed.connect(_on_charge_progress_changed)

	_aura = _make_aura()
	_aura.name = "TankAura"
	_player.add_child.call_deferred(_aura)
	_aura.setup.call_deferred(_player)
	_create_sfx_pool()
	_play_sfx(SFX_REBIRTH_RISE if _player.start_with_rebirth else SFX_PLAYER_SPAWN, -2.5, 1.0, &"SFX")


## Other forms bring their own living-light controller.
func _make_aura() -> TankAuraController:
	return TankAuraController.new()


## Lets another form swap the Tank's sounds for its own.
func _voice(stream: AudioStream) -> AudioStream:
	return stream


func _process(delta: float) -> void:
	if _player == null or not enable_sfx:
		return
	var state := _player.state_machine.current_state
	var cur_name: StringName = state.name if state != null else &""
	if _prev_state_name == &"Dash_RootStep" and cur_name != &"Dash_RootStep":
		_play_sfx(SFX_DASH_RECOVER, -7.5, randf_range(0.94, 1.06), &"Foley")
	_prev_state_name = cur_name

	if cur_name == &"Move_Run":
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = _footstep_interval
			_play_sfx(SFX_FOOTSTEP, -8.5, randf_range(0.90, 1.10), &"Foley")
	else:
		_footstep_timer = 0.08

	if cur_name == &"Idle_Combat" or cur_name == &"Idle_Hub":
		_idle_creak_timer -= delta
		if _idle_creak_timer <= 0.0:
			_idle_creak_timer = randf_range(7.0, 11.5)
			_play_sfx(SFX_IDLE_CREAK, -14.0, randf_range(0.92, 1.08), &"Foley")
	else:
		_idle_creak_timer = maxf(_idle_creak_timer, 4.0)


func _exit_tree() -> void:
	if _hit_stop_active:
		TimeScaleCoordinator.release(_time_scale_key())
		_hit_stop_active = false


func _time_scale_key() -> StringName:
	return StringName("combat_juice_%d" % get_instance_id())


func _get_camera() -> IsometricFollowCamera:
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam is IsometricFollowCamera:
		return cam as IsometricFollowCamera
	var active := get_viewport().get_camera_3d()
	return active as IsometricFollowCamera


func _get_vfx_parent() -> Node:
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return _player.get_parent() if _player != null else self


func _on_hit_stop_requested(duration: float) -> void:
	if not enable_hit_stop or duration <= 0.0:
		return
	if duration >= 0.045:
		_play_sfx(SFX_HITSTOP_SUBTHUD, -4.5, randf_range(0.94, 1.04), &"Impacts")
	var now := Time.get_ticks_msec()
	var target := now + int(clampf(duration, 0.015, 0.14) * 1000.0)
	_hit_stop_until_msec = maxi(_hit_stop_until_msec, target)
	TimeScaleCoordinator.request(_time_scale_key(), hit_stop_time_scale, 20)
	if _hit_stop_active:
		return
	_hit_stop_active = true
	_wait_hit_stop_end()


func _slow_motion(duration: float) -> void:
	if not enable_hit_stop or _hit_stop_active:
		return
	_hit_stop_until_msec = Time.get_ticks_msec() + int(duration * 1000.0)
	_hit_stop_active = true
	TimeScaleCoordinator.request(_time_scale_key(), SLOW_MOTION_SCALE, 10)
	_wait_hit_stop_end()


func _wait_hit_stop_end() -> void:
	while is_inside_tree() and Time.get_ticks_msec() < _hit_stop_until_msec:
		await get_tree().process_frame
	TimeScaleCoordinator.release(_time_scale_key())
	_hit_stop_active = false


func _on_charge_progress_changed(ratio: float) -> void:
	if ratio <= 0.01:
		_charge_ready_played = false
		if _charge_loop_player != null and _charge_loop_player.playing:
			_charge_loop_player.stop()
		return
	if _charge_loop_player != null and not _charge_loop_player.playing:
		_charge_loop_player.play()
	if _charge_loop_player != null:
		_charge_loop_player.pitch_scale = lerpf(0.88, 1.28, ratio)
	if ratio >= 0.99 and not _charge_ready_played:
		_charge_ready_played = true
		_play_sfx(SFX_CHARGE_READY, -3.0, 1.0, &"SFX")


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	if _player == null:
		return
	var origin := _player.global_position
	var fwd := _player.movement.get_forward()

	match event_name:
		&"root_step_dash":
			_fx_dash(origin, fwd)
		&"perfect_dodge":
			_fx_perfect_dodge(origin)
		&"combo_swing_start":
			_fx_combo_start(String(payload.get("attack_name", "")))
		&"combo_swing_active":
			_fx_combo_active(origin, fwd, String(payload.get("attack_name", "")), bool(payload.get("countered", false)))
		&"heavy_charge_start":
			CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.1, 0.5, TankFx.DUST, 6, 1.6, 0.5)
		&"timber_breaker_release":
			_fx_heavy_release(fwd, bool(payload.get("perfect", false)))
		&"timber_breaker_impact":
			_fx_heavy_slam(origin + fwd * (_player.heavy_attack.impact_distance if _player.heavy_attack.impact_distance > 0.0 else SLAM_REACH), fwd, float(payload.get("charge_ratio", 0.5)), bool(payload.get("perfect", false)))
		&"stump_whirl":
			_play_sfx(SFX_COMBO2, -6.0, randf_range(1.05, 1.15), &"SFX")
			_shake(0.07, Vector3.ZERO, 0.0, 0.2)
			TankFx.swing(_player, 0.95, 60.0, -330.0, 0.0, TankFx.GOLD, 0.26, float(payload["reach"]))
			CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.1, float(payload["reach"]) * 0.7, TankFx.DUST, 7, 1.6, 0.5)
		&"gate_up":
			_play_sfx(SFX_COMBO3_WINDUP, -7.0, 1.3, &"SFX")
			_apply_squash(Vector3(1.05, 0.93, 1.05), 0.16)
			CentipedeFx.dust_ring(_host(), origin + fwd * 0.9 + Vector3.UP * 0.1, 0.5, TankFx.DUST, 7, 1.6, 0.5)
		&"gate_block":
			_fx_gate_block(origin, fwd, bool(payload["perfect"]), int(payload["count"]))
		&"gate_broken":
			_play_sfx(SFX_COMBO3_SLAM, 0.0, 0.8, &"Impacts")
			_shake(0.5, -fwd, 0.35, -1.5)
			_on_hit_stop_requested(0.1)
			CentipedeFx.burst(_host(), origin + fwd * 0.9 + Vector3.UP, CentipedeFx.SHARD, TankFx.BARK, 18, 9.0, 0.7, 0.34, 16.0, fwd + Vector3.UP, 70.0)
			FloatingDamageNumber3D.spawn_text(_host(), origin + Vector3.UP * 2.8, "GATE BROKEN", GateGuard.COLOR_LAST, 1.1)
		&"gate_regrown":
			_play_sfx(SFX_CHARGE_READY, -3.0, 1.1, &"SFX")
			TankFx.leaves(_host(), origin + Vector3.UP, 12, 4.0)
		&"maul_flung":
			_play_sfx(SFX_UPPERCUT, 0.0, 0.85, &"SFX")
			_apply_squash(Vector3(0.90, 1.08, 1.12), 0.22)
			_shake(0.30, fwd, 0.30, 1.6)
			CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.1, 0.6, TankFx.DUST, 8, 2.4, 0.6)
		&"maul_caught":
			_play_sfx(SFX_IMPACT_MID, -5.0, 1.2, &"Impacts")
			_apply_squash(Vector3(1.08, 0.92, 1.08), 0.16)
			_shake(0.16, -fwd, 0.14, 0.0)
		&"seismic_root_slam_windup":
			_play_sfx(SFX_SPECIAL_WINDUP, -2.5, randf_range(0.95, 1.05), &"SFX")
			_fx_special_windup(origin)
		&"seismic_root_slam_shockwave":
			_fx_seismic_root_slam(payload.get("origin", origin), fwd, payload.get("reflected", []))
		&"maul_impact":
			_fx_maul_impact(payload.get("position", origin + fwd * 1.2), fwd, int(payload.get("strength", 1)))
		&"kill_blow":
			_shake(0.26, fwd, 0.28, -1.4)
			CentipedeFx.shockwave(_host(), Vector3(payload["position"]) + Vector3.UP * 0.08, 1.9, TankFx.AMBER, 0.28, 0.14)
		&"super_armor_absorb":
			_fx_armor_absorb(origin, fwd)
		&"hit_light_flinch":
			_shake(0.22, -fwd, 0.12, 0.0)
			_play_sfx(SFX_HIT_LIGHT, -2.5, randf_range(0.92, 1.08), &"Impacts")
			_apply_squash(Vector3(1.06, 0.94, 1.06), 0.16)
			_fx_hurt(origin, 0.0)
			# Burns tick often: stopping time for each would stretch them.
			if not bool(payload.get("tick", false)):
				_on_hit_stop_requested(0.03)
		&"hit_heavy_brace":
			_shake(0.60, -fwd, 0.40, -1.6)
			_on_hit_stop_requested(0.09)
			_play_sfx(SFX_HIT_HEAVY, -1.0, randf_range(0.94, 1.04), &"Impacts")
			_fx_hurt(origin, 1.0)
		&"player_death_collapse":
			_fx_death(origin)
		&"player_rebirth_rise":
			_fx_rebirth(origin)
		&"second_life_revive":
			_fx_second_life(origin, payload.get("color", TankFx.GOLD))


func _host() -> Node:
	return _get_vfx_parent()


## Runs `callback` later, unless the player has left the move that asked for it.
func _cue(delay: float, callback: Callable) -> void:
	var state := _player.state_machine.current_state
	var tw := create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback(func() -> void:
		if _player.state_machine.current_state == state:
			callback.call()
	)


func _fx_dash(origin: Vector3, fwd: Vector3) -> void:
	_play_sfx(SFX_DASH, -2.0, randf_range(0.94, 1.06), &"Foley")
	_apply_squash(Vector3(0.90, 0.94, 1.18), 0.20)
	_shake(0.18, fwd, 0.22, 2.4)
	var host := _host()
	CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.12, 0.35, TankFx.DUST, 9, 2.4, 0.7, 0.45)
	CentipedeFx.burst(host, origin + Vector3.UP * 0.5, CentipedeFx.SPARK, TankFx.EMERALD, 12, 8.0, 0.30, 0.40, 2.0, -fwd, 32.0)
	TankFx.cracks(host, origin + fwd * 1.3, fwd, 1.9, 16.0, TankFx.EMERALD, 0.7)
	_trail_puffs(4, 0.055)


## Leaves and dust shed along the dash, spawned where the Tank actually is.
func _trail_puffs(count: int, step: float) -> void:
	for i in range(count):
		_cue(step * float(i + 1), func() -> void:
			var at := _player.global_position + Vector3.UP * 0.8
			TankFx.leaves(_host(), at, 5, 2.4, -_player.movement.get_forward(), 60.0, 0.7)
			CentipedeFx.burst(_host(), at, CentipedeFx.GLOW, TankFx.EMERALD, 2, 0.8, 0.28, 0.9, 0.0)
		)


func _fx_perfect_dodge(origin: Vector3) -> void:
	_play_sfx(SFX_CHARGE_READY, 0.0, 1.3, &"SFX")
	_slow_motion(0.12)
	_shake(0.12, Vector3.ZERO, 0.0, 4.0)
	_aura.flash(6.0)
	var host := _host()
	CentipedeFx.shockwave(host, origin + Vector3.UP * 0.06, 2.6, TankFx.CYAN, 0.35, 0.14)
	CentipedeFx.burst(host, origin + Vector3.UP, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.18, 2.8, 0.0)
	TankFx.leaves(host, origin + Vector3.UP, 16, 6.5, Vector3.UP, 180.0, 0.9)
	FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.7, "PERFECT", TankFx.CYAN, 1.1)


## Overhead swings need their crescent before the hit frame, so they are cued from the start.
func _fx_combo_start(attack_name: String) -> void:
	if not _is_slam(attack_name):
		return
	_play_sfx(SFX_COMBO3_WINDUP, -3.5, randf_range(0.95, 1.05), &"SFX")
	var attack: PlayerAttackData = _player.combo_attacks.back()
	_cue(attack.hitbox_start_time - SLAM_TRAIL_LEAD, func() -> void:
		TankFx.overhead(_player, 1.0, 150.0, -170.0, TankFx.GOLD, 0.17, 2.3)
	)


## Roots reach further or less far than the weapon the form was born with, and their trails show it.
func _reach_of(attack_name: String, usual: float) -> float:
	var list := _player.combo_attacks.duplicate()
	list.append(_player.dash_attack)
	for attack: PlayerAttackData in list:
		if attack != null and attack.attack_name == attack_name and attack.hitbox_size != Vector3.ZERO and _player.root != &"":
			return attack.hitbox_size.x * 0.5 if attack.use_radial_hitbox else attack.hitbox_size.z
	return usual


func _fx_gate_block(origin: Vector3, fwd: Vector3, perfect: bool, count: int) -> void:
	_play_sfx(SFX_ARMOR_DEFLECT, 0.0 if perfect else -2.0, 1.0 + 0.1 * count, &"Impacts")
	_shake(0.34 if perfect else 0.20, -fwd, 0.22, -0.8)
	_on_hit_stop_requested(0.06 if perfect else 0.03)
	_apply_squash(Vector3(1.05, 0.95, 1.10), 0.16)
	_aura.flash(2.0 + count)
	var color := TankFx.CYAN if perfect else TankFx.GOLD
	var at := origin + fwd * 1.1 + Vector3.UP * 1.1
	CentipedeFx.burst(_host(), at, CentipedeFx.STAR, color, 1, 0.0, 0.16, 2.0 + 0.3 * count, 0.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.SPARK, color, 8 + 3 * count, 8.0, 0.3, 0.34, 8.0, fwd + Vector3.UP * 0.4, 60.0)
	FloatingDamageNumber3D.spawn_text(_host(), origin + Vector3.UP * 2.8, "PERFECT" if perfect else "BLOCK %d" % count, color, 1.1 if perfect else 0.9)


func _is_slam(attack_name: String) -> bool:
	var lower := attack_name.to_lower()
	return lower.contains("earthshatter") or lower.contains("combo3")


func _fx_combo_active(origin: Vector3, fwd: Vector3, attack_name: String, countered: bool) -> void:
	var lower := attack_name.to_lower()
	var color := TankFx.CYAN if countered else TankFx.GOLD
	var host := _host()
	if _is_slam(attack_name):
		_play_sfx(SFX_COMBO3_SLAM, 0.0, randf_range(0.95, 1.04), &"Impacts")
		_apply_squash(Vector3(1.10, 0.88, 1.10), 0.22)
		_shake(0.55, fwd, 0.35, -2.2)
		_aura.flash(3.0)
		var slam_pos := origin + fwd * SLAM_REACH
		TankFx.ground_slam(host, slam_pos, fwd, 0.45, color, TankFx.EMERALD)
		TankFx.ground_wave(host, slam_pos, fwd, 3.0, TankFx.EMERALD, 0.55)
	elif lower.contains("scoop") or lower.contains("uppercut"):
		_play_sfx(SFX_UPPERCUT, -1.5, randf_range(0.95, 1.06), &"SFX")
		_apply_squash(Vector3(0.93, 1.12, 0.93), 0.18)
		_shake(0.28, fwd, 0.22, -1.0)
		TankFx.overhead(_player, 1.0, -50.0, 165.0, color, 0.16, _reach_of(attack_name, 2.3))
		CentipedeFx.burst(host, origin + fwd * 1.3 + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.BARK, 7, 8.0, 0.55, 0.20, 16.0, Vector3.UP + fwd * 0.4, 28.0)
		CentipedeFx.burst(host, origin + fwd * 1.2 + Vector3.UP * 0.2, CentipedeFx.PUFF, TankFx.DUST, 5, 3.0, 0.45, 0.8, -0.5, Vector3.UP + fwd * 0.4, 35.0)
	elif lower.contains("whirl"):
		_play_sfx(SFX_COMBO3_SLAM, -2.0, 1.1, &"SFX")
		_apply_squash(Vector3(1.08, 0.92, 1.08), 0.2)
		_shake(0.40, fwd, 0.25, -1.4)
		TankFx.swing(_player, 1.0, 90.0, -350.0, 0.0, color, 0.24, _reach_of(attack_name, 3.4))
		CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 1.6, TankFx.DUST, 14, 4.5, 0.8)
		TankFx.leaves(host, origin + Vector3.UP, 12, 6.0)
	elif lower.contains("bash"):
		_play_sfx(SFX_COMBO1, -2.0, randf_range(0.82, 0.9), &"SFX")
		_shake(0.20, fwd, 0.22, -0.8)
		TankFx.swing(_player, 1.05, 60.0, -120.0, 6.0, color, 0.13, _reach_of(attack_name, 2.35))
		CentipedeFx.burst(host, origin + fwd * 1.5 + Vector3.UP * 0.2, CentipedeFx.PUFF, TankFx.DUST, 6, 4.0, 0.4, 0.7, -0.4, fwd, 35.0)
	else:
		var is_reverse := lower.contains("reverse") or lower.contains("combo2")
		_play_sfx(SFX_COMBO2 if is_reverse else SFX_COMBO1, -2.0, randf_range(0.93, 1.07), &"SFX")
		_apply_squash(Vector3(1.05, 0.96, 1.05), 0.14)
		_shake(0.16, fwd, 0.15, -0.6)
		if is_reverse:
			TankFx.swing(_player, 1.15, -95.0, 185.0, 14.0, color, 0.16, _reach_of(attack_name, 2.35))
		else:
			TankFx.swing(_player, 1.05, 105.0, -195.0, 6.0, color, 0.17, _reach_of(attack_name, 2.35))
		CentipedeFx.burst(host, origin + fwd * 1.5 + Vector3.UP * 0.15, CentipedeFx.PUFF, TankFx.DUST, 4, 2.6, 0.4, 0.6, -0.4, fwd, 60.0)
		TankFx.leaves(host, origin + fwd * 1.4 + Vector3.UP, 3, 4.0, fwd, 60.0, 0.6)


func _fx_heavy_release(fwd: Vector3, perfect: bool) -> void:
	_apply_squash(Vector3(0.94, 1.10, 0.94), 0.14)
	_shake(0.18, fwd, 0.18, 1.2)
	if perfect:
		_play_sfx(SFX_CHARGE_READY, 0.0, 1.18, &"SFX")
		FloatingDamageNumber3D.spawn_text(_host(), _player.global_position + Vector3.UP * 2.8, "PERFECT", TankFx.CYAN, 1.2)
	_cue(_player.heavy_attack.hitbox_start_time - SLAM_TRAIL_LEAD, func() -> void:
		TankFx.overhead(_player, 1.0, 150.0, -170.0, TankFx.CYAN, 0.16, 2.5)
		TankFx.overhead(_player, 1.0, 140.0, -160.0, TankFx.EMERALD, 0.18, 1.9, 0.12)
	)


func _fx_heavy_slam(slam_pos: Vector3, fwd: Vector3, charge_ratio: float, perfect: bool) -> void:
	_play_sfx(SFX_HEAVY_SLAM, lerpf(-1.0, 1.0, charge_ratio), lerpf(1.04, 0.92, charge_ratio), &"Impacts")
	var power := lerpf(0.5, 1.25, charge_ratio) + (0.35 if perfect else 0.0)
	_apply_squash(Vector3(1.14, 0.84, 1.14), 0.26)
	_shake(lerpf(0.55, 0.85, charge_ratio) + (0.12 if perfect else 0.0), fwd, 0.45, lerpf(-1.8, -3.4, charge_ratio))
	_on_hit_stop_requested(lerpf(0.055, 0.085, charge_ratio) + (0.03 if perfect else 0.0))
	_aura.flash(5.0)

	var host := _host()
	TankFx.ground_slam(host, slam_pos, fwd, power, TankFx.CYAN, TankFx.CYAN if perfect else TankFx.EMERALD)
	CentipedeFx.column(host, slam_pos, 0.45, 0.9 * power, 2.2 + power * 1.4, TankFx.CYAN, 0.0, 0.26)
	if charge_ratio >= TankHeavyReleaseSlamState.SHOCKWAVE_MIN_CHARGE:
		TankFx.ground_wave(host, slam_pos, fwd, 3.4 + (0.8 if perfect else 0.0), TankFx.CYAN if perfect else TankFx.EMERALD, 0.72 if perfect else 0.6)
	if perfect:
		CentipedeFx.shockwave(host, slam_pos + Vector3.UP * 0.09, 4.3, TankFx.CYAN, 0.30, 0.07)


func _fx_special_windup(origin: Vector3) -> void:
	_apply_squash(Vector3(1.10, 0.88, 1.10), 0.18)
	_aura.flash(5.0)
	var host := _host()
	CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 0.6, TankFx.DUST, 8, 1.8, 0.6)
	var gather := CentipedeFx.burst(host, origin + Vector3.UP * 0.4, CentipedeFx.GLOW, TankFx.EMERALD, 14, 0.4, 0.42, 0.34, -5.0)
	gather.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gather.emission_sphere_radius = 1.1
	_cue(_player.special_attack.hitbox_start_time - 0.07, func() -> void:
		TankFx.overhead(_player, 1.1, 120.0, -170.0, TankFx.CYAN, 0.14, 2.3)
	)


func _fx_seismic_root_slam(origin: Vector3, fwd: Vector3, reflected: Array) -> void:
	_play_sfx(SFX_ROOT_SLAM, 1.0, randf_range(0.96, 1.03), &"Impacts")
	_apply_squash(Vector3(1.16, 0.82, 1.16), 0.28)
	_shake(0.90, Vector3.DOWN, 0.50, -3.8)
	_on_hit_stop_requested(0.075)
	_aura.flash(6.0)

	var host := _host()
	var floor_at := origin + Vector3.UP * 0.05
	CentipedeFx.dust_ring(host, floor_at + Vector3.UP * 0.1, 1.2, TankFx.DUST, 18, 5.0, 1.0)
	CentipedeFx.shockwave(host, floor_at + Vector3.UP * 0.03, 2.6, TankFx.CYAN, 0.34, 0.18)
	CentipedeFx.burst(host, floor_at + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.STONE, 16, 9.0, 0.7, 0.26, 19.0, Vector3.UP, 55.0)
	CentipedeFx.burst(host, floor_at + Vector3.UP * 0.3, CentipedeFx.SPARK, TankFx.CYAN, 14, 11.0, 0.34, 0.42, 12.0, Vector3.UP, 60.0)
	TankFx.cracks(host, origin, fwd, 4.4, 180.0, TankFx.EMERALD, 1.3)
	CentipedeFx.shockwave(host, floor_at, 4.4, TankFx.EMERALD, 0.44, 0.20)
	TankFx.root_ring(host, origin, 1.55, 7, 0.62, 0.32, 14.0, 0.02)
	TankFx.root_ring(host, origin, 2.9, 12, 0.88, 0.42, 20.0, 0.09)
	TankFx.leaves(host, origin + Vector3.UP * 0.5, 16, 8.0)
	for projectile: Node3D in reflected:
		CentipedeFx.burst(host, projectile.global_position, CentipedeFx.STAR, TankFx.CYAN, 1, 0.0, 0.16, 1.6, 0.0)
		CentipedeFx.burst(host, projectile.global_position, CentipedeFx.SPARK, TankFx.CYAN, 7, 6.0, 0.25, 0.3, 4.0, Vector3.UP, 180.0)
	if not reflected.is_empty():
		_play_sfx(SFX_ARMOR_DEFLECT, -1.0, 1.15, &"Impacts")


func _fx_maul_impact(pos: Vector3, fwd: Vector3, strength: int) -> void:
	var is_heavy := strength >= HitData.HitStrength.HEAVY
	var is_mid := strength == HitData.HitStrength.MID
	var impact_sfx := SFX_IMPACT_HEAVY if is_heavy else (SFX_IMPACT_MID if is_mid else SFX_IMPACT_LIGHT)
	_play_sfx(impact_sfx, 0.0 if is_heavy else -2.5, randf_range(0.93, 1.07), &"Impacts")
	_shake(0.52 if is_heavy else (0.30 if is_mid else 0.18), Vector3.ZERO, 0.0, -1.2 if is_heavy else -0.4)
	var contact := pos + Vector3.UP * 0.35 - fwd * 0.25
	TankFx.impact(_host(), contact, fwd, 1.0 if is_heavy else (0.55 if is_mid else 0.3), TankFx.AMBER)


func _fx_armor_absorb(origin: Vector3, fwd: Vector3) -> void:
	_play_sfx(SFX_ARMOR_DEFLECT, -3.5, randf_range(0.95, 1.05), &"Impacts")
	_aura.flash(3.0)
	var at := origin + Vector3.UP * 1.1 + fwd * 0.4
	CentipedeFx.burst(_host(), at, CentipedeFx.STAR, TankFx.CYAN, 1, 0.0, 0.14, 1.7, 0.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, TankFx.BARK, 7, 5.5, 0.5, 0.18, 15.0, Vector3.UP + fwd, 70.0)


func _fx_hurt(origin: Vector3, power: float) -> void:
	var at := origin + Vector3.UP * 1.1
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, TankFx.BARK, 5 + int(power * 7.0), 5.0 + power * 2.0, 0.5, 0.18, 15.0, Vector3.UP, 80.0)
	TankFx.leaves(_host(), at, 4 + int(power * 6.0), 3.5 + power * 1.5)
	if power > 0.5:
		CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.1, 0.5, TankFx.DUST, 7, 2.2, 0.6)


func _fx_death(origin: Vector3) -> void:
	_shake(0.5, Vector3.ZERO, 0.0, -3.0)
	var host := _host()
	_cue(0.36, func() -> void:
		CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 0.6, TankFx.DUST, 10, 2.4, 0.8)
		TankFx.root_ring(host, origin, 0.95, 7, 0.55, 1.6, -18.0)
	)
	for i in range(4):
		_cue(0.25 + 0.22 * i, func() -> void:
			TankFx.leaves(host, _player.global_position + Vector3.UP * (1.6 - 0.25 * i), 9, 2.4, Vector3.UP, 120.0, 1.5)
			CentipedeFx.burst(host, _player.global_position + Vector3.UP, CentipedeFx.GLOW, TankFx.CYAN, 5, 1.2, 0.9, 0.3, -2.5)
		)


func _fx_rebirth(origin: Vector3) -> void:
	var host := _host()
	TankFx.cracks(host, origin, Vector3.FORWARD, 2.6, 180.0, TankFx.EMERALD, 1.5)
	TankFx.root_ring(host, origin, 0.95, 8, 0.85, 0.65, -14.0)
	TankFx.root_ring(host, origin, 1.6, 9, 0.55, 0.55, 12.0, 0.08)
	for i in range(4):
		_cue(0.12 + 0.14 * i, func() -> void:
			CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 0.6, TankFx.DUST, 7, 1.8, 0.7)
			CentipedeFx.burst(host, origin + Vector3.UP * 0.3, CentipedeFx.SHARD, TankFx.BARK, 5, 6.0, 0.6, 0.2, 16.0, Vector3.UP, 35.0)
		)
	_cue(_player.stats.rebirth_duration * 0.68, func() -> void:
		_aura.flash(6.0)
		_shake(0.35, Vector3.ZERO, 0.0, -1.5)
		CentipedeFx.shockwave(host, origin + Vector3.UP * 0.06, 3.0, TankFx.CYAN, 0.4, 0.16)
		TankFx.leaves(host, origin + Vector3.UP * 1.4, 18, 6.0, Vector3.UP, 140.0, 1.2)
	)


func _fx_second_life(origin: Vector3, color: Color) -> void:
	var host := _host()
	CentipedeFx.shockwave(host, origin, 3.2, color, 0.6)
	CentipedeFx.burst(host, origin + Vector3.UP, CentipedeFx.PETAL, color, 22, 6.0, 0.9, 0.24, 2.0)
	FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.4, "SECOND LIFE", color, 1.4)


func _shake(trauma: float, dir: Vector3, punch_strength: float, fov_delta: float) -> void:
	if not enable_camera_shake:
		return
	var cam := _get_camera()
	if cam == null:
		return
	if trauma > 0.0:
		cam.add_trauma(trauma)
	if punch_strength > 0.0:
		cam.punch(dir, punch_strength)
	if absf(fov_delta) > 0.01:
		cam.fov_kick(fov_delta)


func _apply_squash(target_scale: Vector3, return_duration: float) -> void:
	if not enable_squash_stretch or _player == null or _player.visuals == null:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_player.visuals.scale = _base_visuals_scale * target_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(_player.visuals, "scale", _base_visuals_scale, return_duration)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _create_sfx_pool() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)
	_charge_loop_player = AudioStreamPlayer.new()
	var loop_stream := _voice(SFX_CHARGE_LOOP)
	AudioUtil.ensure_wav_loop(loop_stream)
	_charge_loop_player.stream = loop_stream
	_charge_loop_player.volume_db = -9.0
	_charge_loop_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(_charge_loop_player)


func _play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus_name: StringName = &"SFX") -> void:
	if not enable_sfx or stream == null or _sfx_players.is_empty():
		return
	var p := _sfx_players[_sfx_index % _sfx_players.size()]
	_sfx_index += 1
	p.stream = _voice(stream)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"
	p.play()
