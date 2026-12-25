class_name SproutJuiceController
extends CombatJuiceController
## The Sprout's feedback: small puffs and leaves, light sounds and almost no camera shake, so that the first
## real form feels as strong as it should.

const SFX_SWING1 := preload("res://assets/audio/player/fast/fast_strike_1.wav")
const SFX_SWING2 := preload("res://assets/audio/player/fast/fast_strike_2.wav")
const SFX_TUMBLE := preload("res://assets/audio/player/fast/fast_dash_quick.wav")
const SFX_OUCH := preload("res://assets/audio/player/fast/fast_hit.wav")
const YOUNG_LEAF := Color("#B7E85C")


func _init() -> void:
	_footstep_interval = 0.18


func _voice(stream: AudioStream) -> AudioStream:
	match stream:
		SFX_DASH: return SFX_TUMBLE
		SFX_HIT_LIGHT: return SFX_OUCH
	return stream


func _play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus_name: StringName = &"SFX") -> void:
	if stream == SFX_FOOTSTEP:
		super(stream, volume_db - 9.0, pitch * 2.0, bus_name)
	else:
		super(stream, volume_db, pitch * 1.12, bus_name)


func _fx_dash(origin: Vector3, fwd: Vector3) -> void:
	_play_sfx(SFX_DASH, -4.0, randf_range(1.0, 1.12), &"Foley")
	CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.1, 0.3, TankFx.DUST, 6, 1.6, 0.4)
	TankFx.leaves(_host(), origin + Vector3.UP * 0.5, 5, 2.6, -fwd, 50.0, 0.6)


func _fx_combo_start(_attack_name: String) -> void:
	pass


func _fx_combo_active(origin: Vector3, fwd: Vector3, attack_name: String, countered: bool) -> void:
	var big := attack_name.contains("haymaker")
	var color := RoseFx.POLLEN if countered else YOUNG_LEAF
	_play_sfx(SFX_SWING2 if big else SFX_SWING1, -3.0 if big else -6.0, 0.92 if big else randf_range(1.05, 1.2))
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
	_shake(0.3, Vector3.ZERO, 0.0, -2.0)
	TankFx.leaves(_host(), origin + Vector3.UP * 0.8, 9, 2.2, Vector3.UP, 120.0, 1.6)
	_cue(0.9, func() -> void: CentipedeFx.dust_ring(_host(), origin + Vector3.UP * 0.08, 0.5, TankFx.DUST, 7, 1.4, 0.5))


func _fx_rebirth(origin: Vector3) -> void:
	# A level can start with this, while its nodes are still being added.
	_cue(0.1, func() -> void: TankFx.leaves(_host(), origin + Vector3.UP * 0.2, 5, 1.2, Vector3.UP, 80.0, 1.2))
