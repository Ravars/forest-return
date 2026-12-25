class_name SproutJuiceController
extends CombatJuiceController
## The Sprout's feedback: small puffs and leaves, light sounds and almost no camera shake, so that the first
## real form feels as strong as it should.

const SFX_SPROUT_FOOTSTEP := preload("res://assets/audio/player/sprout/sprout_footstep_tiny.wav")
const SFX_SPROUT_PUNCH1 := preload("res://assets/audio/player/sprout/sprout_punch_1.wav")
const SFX_SPROUT_PUNCH2 := preload("res://assets/audio/player/sprout/sprout_punch_2.wav")
const SFX_SPROUT_PUNCH3 := preload("res://assets/audio/player/sprout/sprout_punch_3.wav")
const SFX_SPROUT_DASH := preload("res://assets/audio/player/sprout/sprout_tumble_dash.wav")
const SFX_SPROUT_HIT := preload("res://assets/audio/player/sprout/sprout_hit_flinch.wav")
const SFX_SPROUT_FALL := preload("res://assets/audio/player/sprout/sprout_fall_quiet.wav")
const YOUNG_LEAF := Color("#B7E85C")


func _init() -> void:
	_footstep_interval = 0.18


func _voice(stream: AudioStream) -> AudioStream:
	match stream:
		SFX_FOOTSTEP: return SFX_SPROUT_FOOTSTEP
		SFX_DASH: return SFX_SPROUT_DASH
		SFX_HIT_LIGHT, SFX_HIT_HEAVY: return SFX_SPROUT_HIT
	return stream


func _play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus_name: StringName = &"SFX") -> void:
	if stream == SFX_FOOTSTEP:
		super(stream, volume_db - 3.0, pitch, bus_name)
	else:
		super(stream, volume_db, pitch, bus_name)


func _fx_dash(origin: Vector3, fwd: Vector3) -> void:
	_play_sfx(SFX_DASH, -4.0, randf_range(1.0, 1.12), &"Foley")
	CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.1, 0.3, TankFx.DUST, 6, 1.6, 0.4)
	TankFx.leaves(_host(), origin + Vector3.UP * 0.5, 5, 2.6, -fwd, 50.0, 0.6)


func _fx_combo_start(_attack_name: String) -> void:
	pass


func _fx_combo_active(origin: Vector3, fwd: Vector3, attack_name: String, countered: bool) -> void:
	var big := attack_name.contains("haymaker")
	var second := attack_name.contains("cross")
	var color := RoseFx.POLLEN if countered else YOUNG_LEAF
	var swing_sfx: AudioStream = SFX_SPROUT_PUNCH3 if big else (SFX_SPROUT_PUNCH2 if second else SFX_SPROUT_PUNCH1)
	_play_sfx(swing_sfx, -2.5 if big else -5.0, randf_range(0.96, 1.06))
	_shake(0.10 if big else 0.03, fwd, 0.10 if big else 0.04, 0.0)
	RoseFx.thrust(_player, 0.7, 1.5 if big else 1.2, 0.55 if big else 0.36, color, 0.18 if big else 0.13)
	if big:
		CentipedeFx.burst(_host(), origin + fwd * 0.8 + Vector3.UP * 0.1, CentipedeFx.PUFF, TankFx.DUST, 4, 2.0, 0.4, 0.5, -0.4, fwd, 60.0)


func _fx_maul_impact(pos: Vector3, fwd: Vector3, strength: int) -> void:
	var big := strength >= HitData.HitStrength.MID
	_play_sfx(SFX_IMPACT_LIGHT, -4.0 if big else -7.0, randf_range(1.05, 1.2), &"Impacts")
	_shake(0.16 if big else 0.08, Vector3.ZERO, 0.0, 0.0)
	TankFx.impact(_host(), pos + Vector3.UP * 0.3 - fwd * 0.2, fwd, 0.32 if big else 0.16, YOUNG_LEAF)


func _fx_death(origin: Vector3) -> void:
	_play_sfx(SFX_SPROUT_FALL, -2.0, 1.0, &"SFX")
	_shake(0.3, Vector3.ZERO, 0.0, -2.0)
	TankFx.leaves(_host(), origin + Vector3.UP * 0.8, 9, 2.2, Vector3.UP, 120.0, 1.6)
	_cue(0.9, func() -> void: CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.08, 0.5, TankFx.DUST, 7, 1.4, 0.5))


func _fx_rebirth(origin: Vector3) -> void:
	# A level can start with this, while its nodes are still being added.
	_cue(0.1, func() -> void: TankFx.leaves(_host(), origin + Vector3.UP * 0.2, 5, 1.2, Vector3.UP, 80.0, 1.2))
