class_name HarvesterP1CraneSweepReverseState
extends HarvesterState
## Backhand after the crane slash, re-aimed at the player during its own shorter warning.

const CLIP := &"P1_CraneSweep_Reverse"
const CLIP_STRIKE := 0.45
const RECOVERY := 0.80
const ACTIVE_TIME := 0.22

var _struck: bool = false


func _begin(_context: Dictionary) -> void:
	_struck = false
	boss.play_windup(CLIP, CLIP_STRIKE, phase_value(data.crane_reverse_windup), 0.0)


func exit() -> void:
	boss.crane_sweep_hitbox.deactivate()


func _tick(delta: float) -> void:
	if elapsed < boss.attack_windup * 0.5:
		boss.movement.face_direction(aim_direction(), delta, 1.6)
	if not _struck and elapsed >= boss.attack_windup:
		_struck = true
		boss.play_strike(CLIP)
		boss.crane_sweep_hitbox.activate(make_hit(data.crane_sweep_damage, data.crane_sweep_knockback))
	if boss.crane_sweep_hitbox.is_active() and elapsed >= boss.attack_windup + ACTIVE_TIME:
		boss.crane_sweep_hitbox.deactivate()
	if elapsed >= boss.attack_windup + RECOVERY:
		boss.finish_attack()
