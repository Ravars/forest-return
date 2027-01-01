class_name StalkerJuiceController
extends CombatJuiceController
## The Bamboo Stalker's feedback: clean arcs at the end of the spear, a clear ring for every tip hit, and bamboo.

const SFX_STALKER_FOOTSTEP := preload("res://assets/audio/player/stalker/stalker_footstep_cane.wav")
const SFX_STALKER_DASH := preload("res://assets/audio/player/stalker/stalker_dash_lowstep.wav")
const SFX_STALKER_THRUST := preload("res://assets/audio/player/stalker/stalker_combo1_thrust.wav")
const SFX_STALKER_SWEEP := preload("res://assets/audio/player/stalker/stalker_combo2_sweep.wav")
const SFX_STALKER_WHIRL := preload("res://assets/audio/player/stalker/stalker_combo3_whirl.wav")
const SFX_STALKER_SKYCHOP := preload("res://assets/audio/player/stalker/stalker_combo4_skychop.wav")
const SFX_STALKER_LOWREAP := preload("res://assets/audio/player/stalker/stalker_dash_lowreap.wav")
const SFX_STALKER_TIP := preload("res://assets/audio/player/stalker/stalker_tip_sweetspot.wav")
const SFX_STALKER_VAULT_CHARGE := preload("res://assets/audio/player/stalker/stalker_vault_charge_loop.wav")
const SFX_STALKER_VAULT_LEAP := preload("res://assets/audio/player/stalker/stalker_vault_leap.wav")
const SFX_STALKER_VAULT_LAND := preload("res://assets/audio/player/stalker/stalker_vault_land_stab.wav")
const SFX_STALKER_GROVE_TWIRL := preload("res://assets/audio/player/stalker/stalker_grove_twirl.wav")
const SFX_STALKER_GROVE_ERUPT := preload("res://assets/audio/player/stalker/stalker_grove_erupt.wav")
const SFX_STALKER_GROVE_WHIP := preload("res://assets/audio/player/stalker/stalker_grove_whip.wav")
const SFX_STALKER_HIT := preload("res://assets/audio/player/stalker/stalker_hit_light.wav")
const SFX_STALKER_DEATH := preload("res://assets/audio/player/stalker/stalker_death.wav")

## The crook is this far into its swing before it hits.
const CROOK_TRAIL_LEAD := 0.07


func _init() -> void:
	_footstep_interval = 0.27


func _make_aura() -> TankAuraController:
	return StalkerAuraController.new()


func _voice(stream: AudioStream) -> AudioStream:
	match stream:
		SFX_FOOTSTEP: return SFX_STALKER_FOOTSTEP
		SFX_DASH: return SFX_STALKER_DASH
		SFX_COMBO1: return SFX_STALKER_THRUST
		SFX_COMBO2: return SFX_STALKER_SWEEP
		SFX_UPPERCUT: return SFX_STALKER_LOWREAP
		SFX_CHARGE_LOOP: return SFX_STALKER_VAULT_CHARGE
		SFX_HEAVY_SLAM: return SFX_STALKER_VAULT_LAND
		SFX_ROOT_SLAM: return SFX_STALKER_GROVE_ERUPT
		SFX_HIT_LIGHT, SFX_HIT_HEAVY: return SFX_STALKER_HIT
	return stream


func _play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus_name: StringName = &"SFX") -> void:
	if stream == SFX_FOOTSTEP:
		super(stream, volume_db - 2.0, pitch, bus_name)
	else:
		super(stream, volume_db, pitch, bus_name)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	match event_name:
		&"combo_swing_active":
			_fx_strike(String(payload.get("attack_name", "")), int(payload.get("hit_index", 0)), bool(payload.get("countered", false)))
		&"stalker_tip_hit":
			_play_sfx(SFX_STALKER_TIP, -1.5, randf_range(0.96, 1.06), &"SFX")
			StalkerFx.tip_hit(_host(), (payload["position"] as Vector3) + Vector3.UP * 0.5, _player.movement.get_forward(), _player.global_position.y)
		&"stalker_joint":
			_fx_joint(int(payload["count"]))
		&"stalker_twirl":
			_fx_twirl(int(payload["index"]), payload["reflected"])
		&"stalker_bamboo_burst":
			_fx_bamboo_burst(payload["position"])
		&"stalker_grove_whip":
			_play_sfx(SFX_STALKER_GROVE_WHIP, -2.5, randf_range(0.94, 1.08), &"SFX")
		&"crook_gather":
			_fx_gather(payload["to"], payload["from"])
		&"cane_thrown":
			_play_sfx(SFX_STALKER_THRUST, -1.0, 1.25)
			_shake(0.12, _player.movement.get_forward(), 0.2, 0.8)
			if bool(payload["perfect"]):
				_fx_perfect_release()
		&"cane_stuck":
			_play_sfx(SFX_STALKER_TIP, -3.0, 0.8, &"Impacts")
			CentipedeFx.shockwave(_host(), payload["position"], 1.1, StalkerFx.SAP, 0.26, 0.12)
			StalkerFx.leaves(_host(), payload["position"], 8, 4.0, -(payload["direction"] as Vector3) + Vector3.UP, 45.0)
		&"cane_caught":
			_play_sfx(SFX_IMPACT_LIGHT, -7.0, 1.4, &"Impacts")
			StalkerFx.leaves(_host(), _player.global_position + Vector3.UP, 4, 2.0)
		&"cane_leap":
			_fx_flight(float(payload["time"]))
		&"cane_torn_out":
			_fx_tear_out(payload["position"], int(payload["joints"]), bool(payload["tore"]))
		&"crook_hooked":
			_play_sfx(SFX_STALKER_TIP, -1.0, 0.75, &"Impacts")
			_shake(0.18, -_player.movement.get_forward(), 0.2, 0.0)
			_on_hit_stop_requested(0.04)
			StalkerFx.hit(_host(), payload["position"], _player.movement.get_forward(), 0.7)
		&"crook_swing":
			_fx_crook_swing(float(payload["time"]))
		&"crook_hurl":
			_play_sfx(SFX_STALKER_SKYCHOP, -1.0, 1.1)
			_apply_squash(Vector3(0.92, 1.0, 1.14), 0.2)
			_shake(0.25, _player.movement.get_forward(), 0.3, 1.0)
			TankFx.overhead(_player, 1.2, 150.0, -150.0, StalkerFx.SAP, 0.18, 2.6)
		&"crook_crash":
			_fx_crash(payload["position"], float(payload["radius"]))
		&"crook_falls":
			_cue(_player.heavy_attack.hitbox_start_time - SLAM_TRAIL_LEAD, func() -> void:
				TankFx.overhead(_player, 1.0, 150.0, -160.0, StalkerFx.SAP, 0.16, 2.8))
		&"crook_smash":
			_fx_crash(_player.global_position + _player.movement.get_forward() * 1.8, 1.9)
		&"heavy_charge_start":
			StalkerFx.leaves(_host(), _player.global_position + Vector3.UP * 0.2, 5, 1.6)
		_:
			super(event_name, payload)


func _fx_dash(origin: Vector3, fwd: Vector3) -> void:
	_play_sfx(SFX_DASH, -2.0, randf_range(0.96, 1.08), &"Foley")
	_apply_squash(Vector3(0.94, 0.94, 1.12), 0.18)
	_shake(0.12, fwd, 0.18, 1.8)
	var host := _host()
	CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 0.3, StalkerFx.DUST, 7, 2.0, 0.55, 0.4)
	for i in 4:
		_cue(0.05 * (i + 1), func() -> void:
			var at := _player.global_position
			StalkerFx.leaves(host, at + Vector3.UP * 0.7, 4, 1.8, -fwd, 60.0)
			CentipedeFx.burst(host, at + Vector3.UP * 0.1, CentipedeFx.PUFF, StalkerFx.DUST, 2, 1.0, 0.35, 0.5, -0.4))


func _fx_perfect_dodge(origin: Vector3) -> void:
	_play_sfx(SFX_CHARGE_READY, 0.0, 1.38, &"SFX")
	_slow_motion(0.12)
	_shake(0.10, Vector3.ZERO, 0.0, 3.8)
	_aura.flash(6.0)
	var host := _host()
	CentipedeFx.shockwave(host, origin + Vector3.UP * 0.06, 2.4, StalkerFx.SAP, 0.34, 0.12)
	CentipedeFx.burst(host, origin + Vector3.UP, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.18, 2.6, 0.0)
	StalkerFx.leaves(host, origin + Vector3.UP, 16, 6.0, Vector3.UP, 180.0, 0.9)
	FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.5, "PERFECT", StalkerFx.SAP, 1.1)


## What comes down from above, and the long crook, need their arcs before they hit.
func _fx_combo_start(attack_name: String) -> void:
	if attack_name in ["crook_hook", "crook_sweep", "crook_trip"]:
		var attack := _player.dash_attack
		for each in _player.combo_attacks:
			if each.attack_name == attack_name:
				attack = each
		_cue(attack.hitbox_start_time - CROOK_TRAIL_LEAD, _fx_crook_arc.bind(attack_name))
	if attack_name.contains("skychop") or attack_name == "crook_gather":
		_play_sfx(SFX_COMBO2, -4.0, 0.86)
		_cue(_player.combo_attacks.back().hitbox_start_time - SLAM_TRAIL_LEAD, func() -> void:
			TankFx.overhead(_player, 1.0, 140.0, -155.0, StalkerFx.SAP, 0.16, 2.75))


func _fx_strike(attack_name: String, index: int, countered: bool) -> void:
	var fwd := _player.movement.get_forward()
	var origin := _player.global_position
	var color := StalkerFx.SAP if countered else StalkerFx.CANE
	var host := _host()
	if attack_name.begins_with("cane_"):
		_fx_cane(attack_name, fwd, color)
	elif attack_name.begins_with("crook_"):
		_fx_crook(attack_name, fwd, color)
	elif attack_name.contains("thrust"):
		_play_sfx(SFX_COMBO1, -2.0, randf_range(0.98, 1.08))
		_shake(0.08, fwd, 0.16, -0.4)
		StalkerFx.thrust(_player, 1.15, _reach_of(attack_name, 2.7), 0.7, color, 0.17)
	elif attack_name.contains("sweep"):
		_play_sfx(SFX_COMBO2, -2.0, randf_range(0.96, 1.05))
		_shake(0.12, fwd, 0.12, -0.5)
		StalkerFx.sweep(_player, 1.1, 105.0, -205.0, -4.0, color, 0.17, _reach_of(attack_name, 2.65))
	elif attack_name.contains("whirl"):
		_play_sfx(SFX_STALKER_WHIRL, -1.5, 0.96 + 0.08 * index)
		_shake(0.10, fwd, 0.08, -0.3)
		StalkerFx.sweep(_player, 1.05, 60.0 + 170.0 * index, 190.0, 5.0, color, 0.17, _reach_of(attack_name, 2.65))
		StalkerFx.leaves(host, origin + Vector3.UP * 0.9, 5, 4.5, Vector3.UP, 95.0)
	elif attack_name.contains("skychop"):
		var at := origin + fwd * 2.1
		_play_sfx(SFX_STALKER_SKYCHOP, -1.0, randf_range(0.96, 1.04), &"Impacts")
		_shake(0.42, fwd, 0.30, -1.9)
		_aura.flash(3.0)
		TankFx.cracks(host, at, fwd, 2.4, 40.0, color, 0.9)
		CentipedeFx.dust_ring(host, at + Vector3.UP * 0.1, 0.5, StalkerFx.DUST, 10, 3.0, 0.7)
		CentipedeFx.burst(host, at + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.STONE, 8, 7.0, 0.6, 0.22, 18.0, Vector3.UP, 45.0)
		for i in 3:
			StalkerFx.stalk(host, at + fwd * (0.5 + 0.55 * i), fwd, 0.62 - 0.08 * i, 0.03 + 0.04 * i, 0.55)
	else:
		_play_sfx(SFX_UPPERCUT, -1.0, 0.9)
		_shake(0.18, fwd, 0.18, -0.7)
		StalkerFx.sweep(_player, 0.45, 105.0, -205.0, 0.0, color, 0.17, _reach_of(attack_name, 2.65))
		CentipedeFx.burst(host, origin + fwd * 1.5 + Vector3.UP * 0.1, CentipedeFx.PUFF, StalkerFx.DUST, 6, 3.0, 0.45, 0.7, -0.4, fwd, 70.0)


## Short and quick, one arc for each cane that cuts.
func _fx_cane(attack_name: String, fwd: Vector3, color: Color) -> void:
	var pitch := 1.12 + 0.07 * (_player as PlayerStalker).joints
	_play_sfx(SFX_COMBO2, -4.0, pitch * randf_range(0.97, 1.05))
	_shake(0.05, fwd, 0.07, -0.2)
	match attack_name:
		"cane_right":
			StalkerFx.sweep(_player, 1.1, 95.0, -165.0, 8.0, color, 0.12, 1.95)
		"cane_left":
			StalkerFx.sweep(_player, 1.0, -95.0, 165.0, 10.0, color, 0.12, 1.95)
		"cane_back":
			StalkerFx.sweep(_player, 1.1, -70.0, 165.0, 0.0, color, 0.12, 1.95)
		"cane_open":
			StalkerFx.sweep(_player, 1.1, -15.0, 125.0, 0.0, color, 0.14, 2.05)
			StalkerFx.sweep(_player, 1.1, 15.0, -125.0, 0.0, color, 0.14, 2.05)
		"cane_chop_right":
			TankFx.overhead(_player, 1.0, 115.0, -145.0, color, 0.13, 2.1, 0.25)
		"cane_chop_left":
			TankFx.overhead(_player, 1.0, 115.0, -145.0, color, 0.13, 2.1, -0.25)
		"cane_cross":
			_play_sfx(SFX_STALKER_LOWREAP, -3.0, 1.15)
			_shake(0.18, fwd, 0.2, -0.8)
			StalkerFx.sweep(_player, 1.0, 85.0, -170.0, 38.0, StalkerFx.SAP, 0.16, 2.3)
			StalkerFx.sweep(_player, 1.0, -85.0, 170.0, -38.0, StalkerFx.SAP, 0.16, 2.3)
			StalkerFx.leaves(_host(), _player.global_position + fwd * 1.4 + Vector3.UP * 0.5, 6, 4.0)
		"cane_spin":
			_play_sfx(SFX_STALKER_WHIRL, -2.0, 1.15)
			StalkerFx.sweep(_player, 0.95, 90.0, -350.0, 0.0, color, 0.20, 2.2)
			StalkerFx.sweep(_player, 0.75, -90.0, -350.0, 0.0, StalkerFx.TEAL, 0.20, 2.0)
			CentipedeFx.dust_ring(_host(), _player.global_position + Vector3.UP * 0.1, 0.8, StalkerFx.DUST, 8, 2.4, 0.55)


## Wide and heavy: the arc hangs in the air while the crook hauls back in.
func _fx_crook(attack_name: String, fwd: Vector3, color: Color) -> void:
	var host := _host()
	var origin := _player.global_position
	match attack_name:
		"crook_gather":
			var at := origin + fwd * 2.1
			_play_sfx(SFX_STALKER_SKYCHOP, 0.0, 0.86, &"Impacts")
			_shake(0.5, fwd, 0.30, -2.2)
			_aura.flash(3.0)
			TankFx.cracks(host, at, fwd, 3.0, 75.0, color, 1.0)
			CentipedeFx.dust_ring(host, at + Vector3.UP * 0.1, 0.6, StalkerFx.DUST, 13, 3.4, 0.8)
			CentipedeFx.burst(host, at + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.STONE, 10, 7.0, 0.6, 0.24, 18.0, Vector3.UP, 45.0)
			return
		"crook_trip":
			_play_sfx(SFX_UPPERCUT, -1.0, 0.85)
			CentipedeFx.burst(host, origin + fwd * 1.8 + Vector3.UP * 0.1, CentipedeFx.PUFF, StalkerFx.DUST, 7, 3.2, 0.5, 0.75, -0.4, fwd, 70.0)
		"crook_hook":
			_play_sfx(SFX_COMBO2, -1.0, 0.78)
		"crook_sweep":
			_play_sfx(SFX_COMBO2, -1.0, 0.72)
	_shake(0.16, fwd, 0.16, -0.6)


func _fx_crook_arc(attack_name: String) -> void:
	match attack_name:
		"crook_hook": StalkerFx.sweep(_player, 0.95, 120.0, -230.0, 0.0, StalkerFx.CANE, 0.22, 3.3)
		"crook_sweep": StalkerFx.sweep(_player, 0.95, -120.0, 230.0, 0.0, StalkerFx.CANE, 0.22, 3.3)
		"crook_trip": StalkerFx.sweep(_player, 0.4, -110.0, 210.0, 0.0, StalkerFx.CANE, 0.19, 3.0)


## Leaves and light along the way, wherever the Stalker is by then.
func _fx_flight(time: float) -> void:
	_play_sfx(SFX_STALKER_VAULT_LEAP, -1.0, 1.2)
	_aura.flash(4.0)
	var host := _host()
	var fwd := _player.movement.get_forward()
	CentipedeFx.dust_ring(host, _player.global_position + Vector3.UP * 0.1, 0.3, StalkerFx.DUST, 8, 2.6, 0.6)
	for i in 5:
		_cue(time * i / 5.0, func() -> void:
			var at := _player.global_position + Vector3.UP * 1.1
			StalkerFx.leaves(host, at, 3, 1.5, -fwd, 60.0, 0.6)
			CentipedeFx.burst(host, at, CentipedeFx.GLOW, StalkerFx.SAP, 2, 0.4, 0.3, 0.6, 0.0))


func _fx_perfect_release() -> void:
	_play_sfx(SFX_CHARGE_READY, 0.0, 1.25)
	FloatingDamageNumber3D.spawn_text(_host(), _player.global_position + Vector3.UP * 2.6, "PERFECT", StalkerFx.SAP, 1.2)


func _fx_tear_out(at: Vector3, joints: int, tore: bool) -> void:
	var host := _host()
	var fwd := _player.movement.get_forward()
	var power := (0.5 if tore else 0.0) + 0.17 * joints
	_play_sfx(SFX_STALKER_LOWREAP, 0.0, 0.95)
	_shake(0.2 + 0.35 * power, -fwd, 0.35, -1.5)
	if not tore:
		return
	_play_sfx(SFX_HEAVY_SLAM, -3.0 + 3.0 * power, 1.2, &"Impacts")
	_on_hit_stop_requested(0.04 + 0.03 * power)
	_aura.flash(4.0)
	CentipedeFx.shockwave(host, at + Vector3.UP * 0.07, 1.6 + power, StalkerFx.SAP, 0.3, 0.16)
	CentipedeFx.burst(host, at + Vector3.UP, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.16, 2.4 + power, 0.0)
	CentipedeFx.burst(host, at + Vector3.UP, CentipedeFx.SPARK, StalkerFx.SAP, 12 + int(power * 12.0), 11.0, 0.3, 0.36, 6.0, Vector3.UP - fwd, 50.0)
	StalkerFx.leaves(host, at + Vector3.UP, 10, 5.0)


## Three arcs, one after the other, go round with the robot.
func _fx_crook_swing(time: float) -> void:
	_play_sfx(SFX_STALKER_WHIRL, 0.0, 0.8)
	_shake(0.12, Vector3.ZERO, 0.0, 1.0)
	for i in 3:
		_cue(time * (0.18 + 0.23 * i), func() -> void:
			_play_sfx(SFX_COMBO2, -5.0, 0.8 + 0.1 * i)
			StalkerFx.sweep(_player, 2.3, -30.0 + 117.0 * i, 125.0, 0.0, StalkerFx.SAP if i == 2 else StalkerFx.CANE, 0.2, 2.5)
			CentipedeFx.dust_ring(_host(), _player.global_position + Vector3.UP * 0.1, 0.9, StalkerFx.DUST, 6, 2.0, 0.55))


func _fx_crash(at: Vector3, radius: float) -> void:
	var host := _host()
	_play_sfx(SFX_HEAVY_SLAM, 0.0, 1.0, &"Impacts")
	_shake(0.55, Vector3.DOWN, 0.35, -2.2)
	_on_hit_stop_requested(0.055)
	TankFx.cracks(host, at, Vector3.FORWARD, radius * 1.05, 180.0, StalkerFx.SAP, 1.0)
	CentipedeFx.shockwave(host, at + Vector3.UP * 0.07, radius, StalkerFx.SAP, 0.32, 0.18)
	CentipedeFx.dust_ring(host, at + Vector3.UP * 0.15, 0.7, StalkerFx.DUST, 13, 3.6, 0.85)
	CentipedeFx.burst(host, at + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.STONE, 11, 8.0, 0.65, 0.24, 18.0, Vector3.UP, 50.0)


## Leaves rush from everyone who is pulled to where they end up.
func _fx_gather(to: Vector3, from: Array) -> void:
	if from.is_empty():
		return
	_play_sfx(SFX_STALKER_GROVE_WHIP, -1.0, 0.85)
	CentipedeFx.shockwave(_host(), to + Vector3.UP * 0.07, 1.6, StalkerFx.SAP, 0.3, 0.14)
	for at: Vector3 in from:
		var way := to - at
		StalkerFx.leaves(_host(), at + Vector3.UP * 0.7, 7, way.length() * 2.6, way.normalized(), 14.0, 0.45)
		SharedFx.arc(_host(), at + Vector3.UP * 0.8, to + Vector3.UP * 0.8, StalkerFx.SAP, 0.07, 0.16)


func _fx_joint(count: int) -> void:
	_play_sfx(SFX_CHARGE_READY, -9.0 + count * 1.5, 1.2 + 0.18 * count)
	_aura.flash(1.5 + count)
	if count == PlayerStalker.MAX_JOINTS:
		var origin := _player.global_position
		CentipedeFx.shockwave(_host(), origin + Vector3.UP * 0.06, 1.7, StalkerFx.SAP, 0.35, 0.14)
		CentipedeFx.burst(_host(), origin + Vector3.UP, CentipedeFx.GLOW, StalkerFx.SAP, 10, 2.4, 0.6, 0.3, -2.0)


func _fx_heavy_release(fwd: Vector3, perfect: bool) -> void:
	var host := _host()
	if _player.root != &"": # these do not vault
		if _player.root == WeaponRoots.CROOK:
			_play_sfx(SFX_STALKER_GROVE_WHIP, 0.0, 0.8)
			_shake(0.14, fwd, 0.2, 1.0)
			StalkerFx.leaves(host, _player.global_position + fwd * 0.8 + Vector3.UP, 7, 7.0, fwd, 25.0, 0.5)
			if perfect:
				_fx_perfect_release()
		else:
			_cue(_player.heavy_attack.hitbox_start_time - SLAM_TRAIL_LEAD, func() -> void:
				StalkerFx.sweep(_player, 1.1, 20.0, -150.0, 20.0, StalkerFx.SAP, 0.20, 2.6)
				StalkerFx.sweep(_player, 1.1, -20.0, 150.0, -20.0, StalkerFx.SAP, 0.20, 2.6))
		return
	var origin := _player.global_position
	_play_sfx(SFX_STALKER_VAULT_LEAP, -1.0, randf_range(0.95, 1.05), &"SFX")
	_shake(0.16, fwd, 0.20, 2.4)
	_aura.flash(4.0)
	if perfect:
		_play_sfx(SFX_CHARGE_READY, 0.0, 1.25)
		FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.6, "PERFECT", StalkerFx.SAP, 1.2)
	_cue(StalkerHeavyVaultState.TAKE_OFF, func() -> void:
		CentipedeFx.dust_ring(host, _player.global_position + fwd * 0.8 + Vector3.UP * 0.1, 0.3, StalkerFx.DUST, 9, 2.6, 0.6)
		StalkerFx.leaves(host, _player.global_position + Vector3.UP * 0.4, 8, 4.0, Vector3.UP - fwd * 0.5, 45.0))
	for i in 5:
		_cue(StalkerHeavyVaultState.TAKE_OFF + 0.065 * (i + 1), func() -> void:
			var up := sin(PI * (i + 1) / 6.0) * 1.1
			StalkerFx.leaves(host, _player.global_position + Vector3.UP * (1.0 + up), 3, 1.5, -fwd, 80.0, 0.8)
			CentipedeFx.burst(host, _player.global_position + Vector3.UP * (1.0 + up), CentipedeFx.GLOW, StalkerFx.SAP, 2, 0.5, 0.4, 0.34, 0.0))


func _fx_heavy_slam(_slam_pos: Vector3, fwd: Vector3, charge_ratio: float, perfect: bool) -> void:
	var host := _host()
	var at := _player.global_position + fwd * StalkerHeavyVaultState.STRIKE_REACH
	_play_sfx(SFX_HEAVY_SLAM, lerpf(-3.0, 0.0, charge_ratio), lerpf(1.25, 1.1, charge_ratio), &"Impacts")
	_apply_squash(Vector3(1.10, 0.88, 1.10), 0.24)
	_shake(lerpf(0.40, 0.65, charge_ratio), fwd, 0.35, lerpf(-1.6, -2.8, charge_ratio))
	_on_hit_stop_requested(lerpf(0.04, 0.065, charge_ratio))
	_aura.flash(5.0)
	var power := lerpf(0.3, 0.9, charge_ratio) + (0.3 if perfect else 0.0)
	TankFx.cracks(host, at, fwd, 1.9 + power * 1.2, 180.0, StalkerFx.SAP, 1.0)
	CentipedeFx.shockwave(host, at + Vector3.UP * 0.06, 1.8 + power, StalkerFx.SAP, 0.34, 0.16)
	CentipedeFx.dust_ring(host, at + Vector3.UP * 0.15, 0.6, StalkerFx.DUST, 12, 3.4, 0.85)
	CentipedeFx.burst(host, at + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.STONE, 8 + int(power * 6.0), 8.0, 0.65, 0.24, 18.0, Vector3.UP, 48.0)
	CentipedeFx.column(host, at, 0.10, 0.5 * power + 0.2, 2.4, StalkerFx.SAP, 0.0, 0.22)


func _fx_bamboo_burst(at: Vector3) -> void:
	var host := _host()
	_play_sfx(SFX_ROOT_SLAM, 0.0, 1.12, &"Impacts")
	_shake(0.45, Vector3.UP, 0.25, -1.5)
	StalkerFx.stalk_ring(host, at, 1.0, 6, 0.85, 0.75, 0.02)
	StalkerFx.stalk_ring(host, at, 2.1, 10, 1.05, 0.85, 0.08)
	CentipedeFx.shockwave(host, at + Vector3.UP * 0.08, 3.0, StalkerFx.TEAL, 0.42, 0.18)
	StalkerFx.leaves(host, at + Vector3.UP * 0.6, 22, 8.0, Vector3.UP, 70.0, 1.0)


func _fx_special_windup(origin: Vector3) -> void:
	_aura.flash(4.0)
	_play_sfx(SFX_STALKER_GROVE_TWIRL, -2.0, 0.94)
	var gather := CentipedeFx.burst(_host(), origin + Vector3.UP * 0.2, CentipedeFx.GLOW, StalkerFx.SAP, 14, 0.4, 0.6, 0.28, -4.0)
	gather.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gather.emission_sphere_radius = 1.6


func _fx_twirl(index: int, reflected: Array) -> void:
	_play_sfx(SFX_STALKER_GROVE_TWIRL, -5.0, 1.0 + 0.06 * index)
	StalkerFx.sweep(_player, 2.25, 120.0 * index, -230.0, 0.0, StalkerFx.TEAL if index % 2 == 0 else StalkerFx.CANE, 0.16, 1.9)
	for projectile: Node3D in reflected:
		StalkerFx.hit(_host(), projectile.global_position, Vector3.UP, 0.5)
	if not reflected.is_empty():
		_play_sfx(SFX_ARMOR_DEFLECT, -2.0, 1.25, &"Impacts")


func _fx_seismic_root_slam(origin: Vector3, fwd: Vector3, _reflected: Array) -> void:
	var host := _host()
	_play_sfx(SFX_ROOT_SLAM, 1.0, randf_range(0.96, 1.04), &"Impacts")
	_apply_squash(Vector3(1.12, 0.86, 1.12), 0.26)
	_shake(0.65, Vector3.DOWN, 0.40, -3.0)
	_on_hit_stop_requested(0.06)
	_aura.flash(6.0)
	TankFx.cracks(host, origin, fwd, 3.0, 180.0, StalkerFx.SAP, 1.2)
	CentipedeFx.shockwave(host, origin + Vector3.UP * 0.07, 3.3, StalkerFx.TEAL, 0.42, 0.20)
	CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.12, 1.4, StalkerFx.DUST, 16, 4.4, 0.95)
	CentipedeFx.burst(host, origin + Vector3.UP * 0.2, CentipedeFx.SHARD, TankFx.STONE, 14, 8.5, 0.7, 0.24, 18.0, Vector3.UP, 55.0)
	StalkerFx.leaves(host, origin + Vector3.UP * 0.6, 24, 8.0, Vector3.UP, 75.0, 1.0)


func _fx_maul_impact(pos: Vector3, fwd: Vector3, strength: int) -> void:
	var power := [0.2, 0.55, 1.0][clampi(strength, 0, 2)] as float
	_play_sfx([SFX_IMPACT_LIGHT, SFX_IMPACT_MID, SFX_IMPACT_HEAVY][clampi(strength, 0, 2)], -4.0 + power * 3.0, randf_range(1.05, 1.2), &"Impacts")
	_shake(0.10 + power * 0.25, Vector3.ZERO, 0.0, -0.4 - power * 0.5)
	StalkerFx.hit(_host(), pos + Vector3.UP * 0.35 - fwd * 0.2, fwd, power)


func _fx_hurt(origin: Vector3, power: float) -> void:
	CentipedeFx.burst(_host(), origin + Vector3.UP * 1.1, CentipedeFx.SHARD, StalkerFx.CANE, 4 + int(power * 6.0), 5.0 + power * 2.0, 0.5, 0.18, 15.0, Vector3.UP, 80.0)
	StalkerFx.leaves(_host(), origin + Vector3.UP * 1.1, 5 + int(power * 8.0), 3.5 + power * 2.0)


func _fx_death(origin: Vector3) -> void:
	_play_sfx(SFX_STALKER_DEATH, -1.5, 1.0, &"SFX")
	_shake(0.4, Vector3.ZERO, 0.0, -3.0)
	var host := _host()
	for i in 5:
		_cue(0.3 + 0.24 * i, func() -> void:
			StalkerFx.leaves(host, _player.global_position + Vector3.UP * (1.5 - 0.22 * i), 7, 2.2, Vector3.UP, 120.0, 1.5)
			CentipedeFx.burst(host, _player.global_position + Vector3.UP * 0.8, CentipedeFx.GLOW, StalkerFx.SAP, 4, 1.0, 0.9, 0.28, -2.5))
	_cue(1.15, func() -> void: CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 0.6, StalkerFx.DUST, 10, 2.4, 0.8))


func _fx_rebirth(origin: Vector3) -> void:
	var host := _host()
	TankFx.cracks(host, origin, Vector3.FORWARD, 2.2, 180.0, StalkerFx.SAP, 1.4)
	StalkerFx.stalk_ring(host, origin, 1.15, 8, 0.75, 1.0, 0.05)
	for i in 4:
		_cue(0.12 + 0.14 * i, func() -> void: StalkerFx.leaves(host, origin + Vector3.UP * 0.4, 6, 3.0, Vector3.UP, 40.0, 1.0))
	_cue(_player.stats.rebirth_duration * 0.68, func() -> void:
		_aura.flash(6.0)
		_shake(0.3, Vector3.ZERO, 0.0, -1.5)
		CentipedeFx.shockwave(host, origin + Vector3.UP * 0.06, 2.8, StalkerFx.SAP, 0.4, 0.16)
		StalkerFx.leaves(host, origin + Vector3.UP * 1.3, 20, 6.0, Vector3.UP, 130.0, 1.2))
