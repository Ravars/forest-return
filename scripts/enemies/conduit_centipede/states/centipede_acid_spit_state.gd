class_name CentipedeAcidSpitState
extends CentipedeState
## Ranged answer to kiting: rears up and spits fans of slow acid globs.
## The globs count as light projectiles, so the Tank's Root-Slam throws them back.

const CLIP := &"Acid_Spit"
const CLIP_STRIKE := 0.45
const WAVE_INTERVAL := 0.28
const RECOVERY := 0.42

var _waves: int = 1
var _fired: int = 0


func _begin(_context: Dictionary) -> void:
	_fired = 0
	_waves = clampi(phase_value(data.acid_spit_waves), 1, 3)
	boss.ai.begin_attack(name, data.acid_spit_cooldown)
	boss.play_windup(CLIP, CLIP_STRIKE, CLIP_STRIKE + 0.10)


func _tick(delta: float) -> void:
	boss.movement.face_direction(aim_direction(), delta, 1.8 if _fired == 0 else 0.8)
	while _fired < _waves and elapsed >= boss.attack_windup + WAVE_INTERVAL * float(_fired):
		if _fired == 0:
			boss.play_strike(CLIP)
		# Alternate waves shift by half a gap so standing between two globs is not a safe spot.
		var offset := data.acid_spit_spread_degrees * 0.5 if _fired % 2 == 1 else 0.0
		boss.fire_acid_globs(boss.movement.get_forward(), int(phase_value(data.acid_spit_globs)), offset)
		boss.vfx.play_acid_spit()
		_fired += 1
	if elapsed >= boss.attack_windup + WAVE_INTERVAL * float(_waves - 1) + RECOVERY:
		boss.finish_attack()
