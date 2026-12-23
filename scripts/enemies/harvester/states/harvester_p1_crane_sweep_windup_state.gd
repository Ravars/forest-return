class_name HarvesterP1CraneSweepWindupState
extends HarvesterState
## Coils the crane back while the floor warning fills, then hands over to the slash.

const CLIP := &"P1_CraneSweep_Windup"
const CLIP_LENGTH := 0.85


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"P1_CraneSweep_Windup", data.crane_sweep_cooldown)
	boss.play_windup(CLIP, CLIP_LENGTH, phase_value(data.crane_sweep_windup))


func _tick(delta: float) -> void:
	# The aim locks before the strike so the warning on the floor stays honest.
	if elapsed < boss.attack_windup * 0.6:
		boss.movement.face_direction(aim_direction(), delta, 1.3)
	if elapsed >= boss.attack_windup:
		state_machine.transition_to(&"P1_CraneSweep_Slash")
