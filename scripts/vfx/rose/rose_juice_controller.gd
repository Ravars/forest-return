class_name RoseJuiceController
extends CombatJuiceController
## The Briar Rose's feedback: petals instead of rubble, quick light hit-stop, small camera moves.
## Heavier shake and slow blooms are saved for the detonations.

const SFX_ROSE_FOOTSTEP := preload("res://assets/audio/player/rose/rose_footstep_light.wav")
const SFX_ROSE_DASH := preload("res://assets/audio/player/rose/rose_dash_petalstep.wav")
const SFX_ROSE_PERFECT_DODGE := preload("res://assets/audio/player/rose/rose_perfect_dodge.wav")
const SFX_ROSE_THRUST := preload("res://assets/audio/player/rose/rose_combo1_thrust.wav")
const SFX_ROSE_CUT := preload("res://assets/audio/player/rose/rose_combo2_cut.wav")
const SFX_ROSE_FLURRY := preload("res://assets/audio/player/rose/rose_combo3_flurry.wav")
const SFX_ROSE_PIROUETTE := preload("res://assets/audio/player/rose/rose_combo4_pirouette.wav")
const SFX_ROSE_FLECHE := preload("res://assets/audio/player/rose/rose_dash_fleche.wav")
const SFX_ROSE_LANCE_CHARGE := preload("res://assets/audio/player/rose/rose_lance_charge_loop.wav")
const SFX_ROSE_LANCE_RELEASE := preload("res://assets/audio/player/rose/rose_lance_release.wav")
const SFX_ROSE_TEMPEST := preload("res://assets/audio/player/rose/rose_tempest_loop.wav")
const SFX_ROSE_REFLECT := preload("res://assets/audio/player/rose/rose_tempest_reflect.wav")
const SFX_ROSE_BUD_PLANT := preload("res://assets/audio/player/rose/rose_bud_plant.wav")
const SFX_ROSE_BUD_BLOOM := preload("res://assets/audio/player/rose/rose_bud_bloom.wav")
const SFX_ROSE_HIT := preload("res://assets/audio/player/rose/rose_hit_light.wav")
const SFX_ROSE_DEATH := preload("res://assets/audio/player/rose/rose_death.wav")
const SFX_ROSE_BURST := preload("res://assets/audio/player/fast/fast_special_burst.wav")
const LANCE_TRAIL_STEP := 0.045


func _init() -> void:
	_footstep_interval = 0.23


func _make_aura() -> TankAuraController:
	return RoseAuraController.new()


func _voice(stream: AudioStream) -> AudioStream:
	match stream:
		SFX_FOOTSTEP: return SFX_ROSE_FOOTSTEP
		SFX_DASH: return SFX_ROSE_DASH
		SFX_COMBO1: return SFX_ROSE_THRUST
		SFX_COMBO2: return SFX_ROSE_CUT
		SFX_UPPERCUT: return SFX_ROSE_FLECHE
		SFX_CHARGE_LOOP: return SFX_ROSE_LANCE_CHARGE
		SFX_ROOT_SLAM, SFX_HEAVY_SLAM, SFX_COMBO3_SLAM: return SFX_ROSE_BURST
		SFX_HIT_LIGHT, SFX_HIT_HEAVY: return SFX_ROSE_HIT
	return stream


func _play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus_name: StringName = &"SFX") -> void:
	if stream == SFX_FOOTSTEP:
		super(stream, volume_db - 2.0, pitch, bus_name)
	else:
		super(stream, volume_db, pitch, bus_name)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	match event_name:
		&"rose_bloom":
			_fx_bloom(payload["position"], int(payload["count"]), bool(payload["full"]))
		&"rose_tempest_tick":
			_fx_tempest_tick(int(payload["index"]), payload.get("reflected", []))
		&"combo_swing_active":
			_fx_strike(String(payload.get("attack_name", "")), int(payload.get("hit_index", 0)), bool(payload.get("countered", false)))
		&"whip_crack":
			_fx_crack(float(payload["reach"]), int(payload["count"]))
		&"heavy_charge_start":
			RoseFx.petal_ring(_host(), _player.global_position + Vector3.UP * 0.15, 0.4, 8, 1.4)
		_:
			super(event_name, payload)


func _fx_dash(origin: Vector3, fwd: Vector3) -> void:
	_play_sfx(SFX_DASH, -2.0, randf_range(0.96, 1.12), &"Foley")
	_shake(0.08, fwd, 0.16, 1.6)
	var host := _host()
	RoseFx.blossom(host, origin + Vector3.UP * 0.05, 1.7, 0.5, false)
	RoseFx.petals(host, origin + Vector3.UP * 0.8, 12, 4.5, -fwd, 45.0)
	for i in range(4):
		_cue(0.05 * float(i + 1), func() -> void:
			RoseFx.petals(host, _player.global_position + Vector3.UP * 0.8, 6, 1.6, -fwd, 80.0, 0.9)
		)


func _fx_perfect_dodge(origin: Vector3) -> void:
	_play_sfx(SFX_ROSE_PERFECT_DODGE, -1.0, randf_range(0.96, 1.04), &"SFX")
	_slow_motion(0.12)
	_shake(0.08, Vector3.ZERO, 0.0, 3.5)
	_aura.flash(6.0)
	var host := _host()
	RoseFx.blossom(host, origin + Vector3.UP * 1.0, 2.6, 0.55)
	RoseFx.petals(host, origin + Vector3.UP, 26, 6.0, Vector3.UP, 180.0, 1.1)
	CentipedeFx.shockwave(host, origin + Vector3.UP * 0.06, 2.2, RoseFx.POLLEN, 0.32, 0.10)
	FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.2, "PERFECT", RoseFx.POLLEN, 1.1)


## The Tank cues its overhead trail here; the Rose's streaks fire with each strike instead.
func _fx_combo_start(_attack_name: String) -> void:
	pass


func _fx_strike(attack_name: String, index: int, countered: bool) -> void:
	var fwd := _player.movement.get_forward()
	var origin := _player.global_position
	var color := RoseFx.POLLEN if countered else RoseFx.PETAL
	var host := _host()
	if attack_name.begins_with("whip_"):
		_fx_lash(attack_name, index, color)
	elif attack_name.contains("thrust"):
		_play_sfx(SFX_COMBO1, -3.0, randf_range(1.0, 1.12))
		_shake(0.05, fwd, 0.10, -0.3)
		RoseFx.thrust(_player, 1.0, _reach_of(attack_name, 2.5), 0.62, color, 0.16)
	elif attack_name.contains("cut"):
		_play_sfx(SFX_COMBO2, -3.0, randf_range(1.0, 1.1))
		_shake(0.06, fwd, 0.10, -0.3)
		RoseFx.swing(_player, host, 1.0, 100.0, -185.0, -10.0, color, 0.15, _reach_of(attack_name, 2.3))
	elif attack_name.contains("flurry"):
		_play_sfx(SFX_ROSE_FLURRY, -3.0, 0.96 + 0.06 * index)
		_shake(0.05, fwd, 0.08, -0.2)
		RoseFx.thrust(_player, [1.15, 0.80, 1.0][index % 3], _reach_of(attack_name, 2.6), 0.5, color, 0.13, [7.0, -7.0, 0.0][index % 3])
	elif attack_name.contains("pirouette"):
		if index == 0:
			_play_sfx(SFX_ROSE_PIROUETTE, -1.5, 0.98)
			RoseFx.swing(_player, host, 0.95, 90.0, -350.0, 5.0, color, 0.20, _reach_of(attack_name, 2.0))
			RoseFx.blossom(host, origin + Vector3.UP * 0.05, 2.6, 0.5, false)
			return
		_play_sfx(SFX_ROSE_PIROUETTE, 0.0, 1.06)
		_play_sfx(SFX_ROOT_SLAM, -9.0, 1.35)
		_shake(0.24, fwd, 0.24, -1.4)
		_aura.flash(3.0)
		RoseFx.thrust(_player, 0.95, 4.2, 1.15, color, 0.24)
		RoseFx.petals(host, origin + fwd * 2.2 + Vector3.UP * 0.8, 22, 9.0, fwd, 24.0, 0.8)
		RoseFx.petal_ring(host, origin + fwd * 1.4 + Vector3.UP * 0.2, 0.5, 8, 2.4)
	else:
		_play_sfx(SFX_UPPERCUT, -1.0, 0.95)
		_shake(0.12, fwd, 0.20, 1.0)
		RoseFx.thrust(_player, 1.0, 3.2, 0.8, color, 0.22)
		RoseFx.petals(host, origin + Vector3.UP, 10, 4.0, -fwd, 50.0)


## The whip draws arcs where the rapier draws lines, and its end cracks.
func _fx_lash(attack_name: String, index: int, color: Color) -> void:
	var host := _host()
	var fwd := _player.movement.get_forward()
	var reach := _reach_of(attack_name, 4.0)
	match attack_name:
		"whip_cut":
			_play_sfx(SFX_COMBO2, -2.0, randf_range(0.84, 0.92))
			RoseFx.swing(_player, host, 0.95, 105.0, -205.0, 4.0, color, 0.18, reach)
		"whip_eight":
			_play_sfx(SFX_ROSE_FLURRY, -3.0, 0.86 + 0.07 * index)
			var side := 1.0 if index % 2 == 0 else -1.0
			RoseFx.swing(_player, host, 1.0, 85.0 * side, -165.0 * side, 14.0 * side, color, 0.15, reach * 0.9)
		"whip_spin":
			_play_sfx(SFX_ROSE_PIROUETTE, -1.0 + index, 0.92 + 0.10 * index)
			RoseFx.swing(_player, host, 0.9 + 0.2 * index, 60.0, -345.0, 5.0 - 10.0 * index, color, 0.22, reach)
			if index == 0:
				RoseFx.blossom(host, _player.global_position + Vector3.UP * 0.05, 2.6, 0.5, false)
			else:
				_shake(0.20, fwd, 0.16, -1.0)
				_aura.flash(3.0)
				RoseFx.petal_ring(host, _player.global_position + Vector3.UP * 0.6, 1.2, 16, reach * 1.5)
			return
		_:
			_play_sfx(SFX_UPPERCUT if attack_name == "whip_underlash" else SFX_COMBO1, -2.0, randf_range(0.84, 0.92))
			_fx_upright(reach, color, attack_name == "whip_underlash")
	_shake(0.07, fwd, 0.10, -0.4)
	RoseFx.prick(host, _player.global_position + fwd * reach * 0.93 + Vector3.UP * 0.8, fwd, 0.35)
	RoseFx.petals(host, _player.global_position + fwd * reach * 0.85 + Vector3.UP * 0.8, 6, 3.0, fwd, 60.0, 0.6)


## An arc that stands on edge: down over the head, or up from the ground.
func _fx_upright(reach: float, color: Color, rising: bool) -> void:
	var fwd := _player.movement.get_forward()
	var upright := Basis(Vector3.UP, -fwd.cross(Vector3.UP), -fwd)
	var from := Transform3D(upright, _player.global_position + Vector3.UP * 0.9)
	SharedFx.slash(_host(), from, reach * 0.72, reach * 0.98, -12.0 if rising else 105.0, 75.0 if rising else -105.0, color, 0.17)


## The crack itself: a ring as wide as it reaches, and petals torn loose along the lash.
func _fx_crack(reach: float, count: int) -> void:
	var host := _host()
	var origin := _player.global_position
	var fwd := _player.movement.get_forward()
	_play_sfx(SFX_ROSE_LANCE_RELEASE, 0.0, 1.3)
	_shake(0.20 + 0.04 * count, fwd, 0.25, -1.2)
	_fx_upright(_player.heavy_attack.hitbox_size.z, RoseFx.POLLEN, false)
	RoseFx.prick(host, origin + fwd * _player.heavy_attack.hitbox_size.z * 0.93 + Vector3.UP * 0.5, fwd, 1.0)
	CentipedeFx.shockwave(host, origin + Vector3.UP * 0.07, reach, RoseFx.PETAL, 0.32, 0.10)
	RoseFx.petal_ring(host, origin + Vector3.UP * 0.3, 0.8, 18, reach * 1.6, 0.6)


func _fx_heavy_release(fwd: Vector3, perfect: bool) -> void:
	var host := _host()
	var origin := _player.global_position
	if _player.root == WeaponRoots.BRAMBLE_WHIP:
		if perfect:
			_play_sfx(SFX_CHARGE_READY, 0.0, 1.3)
			FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.2, "PERFECT", RoseFx.POLLEN, 1.2)
		return
	_play_sfx(SFX_ROSE_LANCE_RELEASE, -1.0, randf_range(0.96, 1.06))
	_shake(0.16, fwd, 0.35, 3.0)
	_aura.flash(5.0)
	RoseFx.thrust(_player, 1.0, 3.6, 1.0, RoseFx.POLLEN if perfect else RoseFx.BLUSH, 0.34)
	RoseFx.blossom(host, origin + Vector3.UP * 0.9, 2.4 if perfect else 1.7, 0.5)
	CentipedeFx.dust_ring(host, origin + Vector3.UP * 0.1, 0.4, RoseFx.DUST, 7, 2.2, 0.5)
	for i in range(6):
		_cue(LANCE_TRAIL_STEP * float(i + 1), func() -> void:
			RoseFx.petals(host, _player.global_position + Vector3.UP * 0.9, 7, 2.2, -fwd, 90.0, 1.0)
			CentipedeFx.burst(host, _player.global_position + Vector3.UP * 0.9, CentipedeFx.GLOW, RoseFx.POLLEN, 2, 0.6, 0.5, 0.3, 0.0)
		)
	if perfect:
		_play_sfx(SFX_CHARGE_READY, 0.0, 1.3)
		FloatingDamageNumber3D.spawn_text(host, origin + Vector3.UP * 2.2, "PERFECT", RoseFx.POLLEN, 1.2)


## Here the lance lands: the skid ends in a flourish rather than a crater.
func _fx_heavy_slam(_slam_pos: Vector3, fwd: Vector3, charge_ratio: float, perfect: bool) -> void:
	var host := _host()
	var at := _player.global_position
	_shake(0.10 + 0.14 * charge_ratio, fwd, 0.18, -1.2)
	RoseFx.petal_ring(host, at + Vector3.UP * 0.15, 0.5, 8 + int(charge_ratio * 10.0), 3.0)
	if charge_ratio > 0.6:
		RoseFx.mandala(host, at, 1.7 if not perfect else 2.3, 0.16, 0.2)


func _fx_special_windup(origin: Vector3) -> void:
	_aura.flash(5.0)
	var host := _host()
	_play_sfx(SFX_ROSE_TEMPEST, -2.5, 1.0)
	RoseFx.mandala(host, origin, 3.4, 0.7, 0.35)
	var gather := CentipedeFx.burst(host, origin + Vector3.UP * 0.8, CentipedeFx.GLOW, RoseFx.POLLEN, 14, 0.4, 0.4, 0.26, -2.0)
	gather.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gather.emission_sphere_radius = 1.2
	# A funnel of petals that travels with the dancer.
	for tone: Color in [RoseFx.PETAL, RoseFx.IVORY, RoseFx.ROSE]:
		var storm := CentipedeFx.make_particles(CentipedeFx.PETAL, tone, 18, 0.6, 0.62, 0.24, -2.4)
		storm.explosiveness = 0.0
		storm.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		storm.emission_ring_axis = Vector3.UP
		storm.emission_ring_radius = 2.1
		storm.emission_ring_inner_radius = 1.1
		storm.emission_ring_height = 0.5
		storm.tangential_accel_min = 26.0
		storm.tangential_accel_max = 40.0
		storm.radial_accel_min = -22.0
		storm.radial_accel_max = -12.0
		_player.add_child(storm)
		storm.position = Vector3.UP * 0.4
		storm.emitting = true
		var tw := storm.create_tween()
		tw.tween_interval(0.82)
		tw.tween_callback(func() -> void: storm.emitting = false)
		tw.tween_interval(0.8)
		tw.tween_callback(storm.queue_free)


func _fx_tempest_tick(index: int, reflected: Array) -> void:
	var host := _host()
	_play_sfx(SFX_COMBO2 if index % 2 == 0 else SFX_COMBO1, -3.0, 0.92 + 0.07 * index)
	_shake(0.10, Vector3.ZERO, 0.0, 0.5)
	var start := -100.0 * index
	RoseFx.swing(_player, host, 0.75 + 0.22 * (index % 3), start, -250.0, 6.0 if index % 2 == 0 else -8.0, RoseFx.PETAL if index % 2 == 0 else RoseFx.BLUSH, 0.2, 3.0)
	for projectile: Node3D in reflected:
		RoseFx.prick(host, projectile.global_position, Vector3.UP, 0.8)
	if not reflected.is_empty():
		_play_sfx(SFX_ROSE_REFLECT, -1.5, randf_range(0.95, 1.08), &"Impacts")


func _fx_seismic_root_slam(origin: Vector3, _fwd: Vector3, _reflected: Array) -> void:
	var host := _host()
	_play_sfx(SFX_ROOT_SLAM, 0.0, randf_range(0.96, 1.04), &"Impacts")
	_shake(0.45, Vector3.UP, 0.25, -2.6)
	_on_hit_stop_requested(0.05)
	_aura.flash(6.0)
	RoseFx.blossom(host, origin + Vector3.UP * 0.08, 6.6, 0.75, false)
	RoseFx.petals(host, origin + Vector3.UP * 0.8, 40, 9.0, Vector3.UP, 85.0, 1.3, 0.25)
	RoseFx.petal_ring(host, origin + Vector3.UP * 0.3, 1.2, 28, 7.0, 0.9)
	CentipedeFx.shockwave(host, origin + Vector3.UP * 0.07, 3.6, RoseFx.IVORY, 0.36, 0.12)


func _fx_bloom(at: Vector3, count: int, full: bool) -> void:
	RoseFx.bloom(_host(), at, _player.global_position.y, count, full)
	_play_sfx(SFX_ROSE_BUD_BLOOM, -1.5 if full else -5.0, 0.90 + 0.05 * count, &"SFX")
	_shake(0.34 if full else 0.10 + 0.03 * count, Vector3.ZERO, 0.0, -1.6 if full else -0.4)
	if full:
		_play_sfx(SFX_ROOT_SLAM, -4.0, 1.25, &"Impacts")
		_on_hit_stop_requested(0.06)


func _fx_maul_impact(pos: Vector3, fwd: Vector3, strength: int) -> void:
	var power := [0.15, 0.5, 1.0][clampi(strength, 0, 2)] as float
	_play_sfx(SFX_IMPACT_LIGHT if strength < HitData.HitStrength.HEAVY else SFX_IMPACT_MID, -5.0 + power * 3.0, randf_range(1.15, 1.35), &"Impacts")
	_play_sfx(SFX_ROSE_BUD_PLANT, -6.5, randf_range(0.94, 1.08), &"SFX")
	_shake(0.06 + power * 0.16, Vector3.ZERO, 0.0, -0.3 - power * 0.5)
	RoseFx.prick(_host(), pos + Vector3.UP * 0.35 - fwd * 0.2, fwd, power)


func _fx_armor_absorb(origin: Vector3, _fwd: Vector3) -> void:
	_play_sfx(SFX_ARMOR_DEFLECT, -6.0, 1.3, &"Impacts")
	RoseFx.petals(_host(), origin + Vector3.UP, 8, 5.0)


func _fx_hurt(origin: Vector3, power: float) -> void:
	RoseFx.petals(_host(), origin + Vector3.UP * 1.1, 10 + int(power * 14.0), 4.0 + power * 2.0, Vector3.UP, 100.0, 1.0)
	CentipedeFx.burst(_host(), origin + Vector3.UP, CentipedeFx.PETAL, RoseFx.LEAF, 3 + int(power * 4.0), 4.0, 0.7, 0.18, 6.0)


func _fx_death(origin: Vector3) -> void:
	var host := _host()
	_play_sfx(SFX_ROSE_DEATH, -1.5, 1.0, &"SFX")
	_shake(0.35, Vector3.ZERO, 0.0, -3.0)
	RoseFx.petals(host, origin + Vector3.UP * 1.2, 26, 5.0, Vector3.UP, 120.0, 1.6)
	for i in range(5):
		_cue(0.3 + 0.2 * i, func() -> void:
			RoseFx.petals(host, _player.global_position + Vector3.UP * 0.9, 6, 1.6, Vector3.UP, 120.0, 1.6)
			CentipedeFx.burst(host, _player.global_position + Vector3.UP * 0.6, CentipedeFx.GLOW, RoseFx.POLLEN, 4, 0.9, 1.0, 0.24, -2.0)
		)
	_cue(0.5, func() -> void: RoseFx.mandala(host, origin, 1.5, 0.6, 1.2))


func _fx_rebirth(origin: Vector3) -> void:
	var host := _host()
	RoseFx.mandala(host, origin, 2.2, 0.8, 0.5)
	for i in range(4):
		_cue(0.15 + 0.16 * i, func() -> void:
			RoseFx.petals(host, origin + Vector3.UP * 0.4, 7, 2.4, Vector3.UP, 50.0, 1.1)
			CentipedeFx.burst(host, origin + Vector3.UP * 0.3, CentipedeFx.GLOW, RoseFx.POLLEN, 4, 1.4, 0.8, 0.24, -2.0)
		)
	_cue(_player.stats.rebirth_duration * 0.66, func() -> void:
		_aura.flash(6.0)
		_shake(0.2, Vector3.ZERO, 0.0, -1.5)
		RoseFx.blossom(host, origin + Vector3.UP * 0.06, 4.2, 0.8, false)
		RoseFx.petals(host, origin + Vector3.UP * 1.3, 34, 6.5, Vector3.UP, 130.0, 1.4)
	)
