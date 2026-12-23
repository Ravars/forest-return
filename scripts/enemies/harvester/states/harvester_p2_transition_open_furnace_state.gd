class_name HarvesterP2TransitionOpenFurnaceState
extends HarvesterState
## 50% HP: the furnace bursts open, throws the players back and chains into the first intake.

## Fraction of the clip at which the doors burst.
const BLAST_FRACTION := 0.51

var _blasted: bool = false


func _begin(_context: Dictionary) -> void:
	_blasted = false
	boss.hurtbox.invulnerable = true
	boss.deactivate_all_attack_hitboxes()
	boss.anim_controller.play_scaled_to_duration(&"P2_Transition_OpenFurnace", data.phase2_transition_duration, 0.06, true)


func exit() -> void:
	if not boss.health.is_dead:
		boss.hurtbox.invulnerable = false


func _tick(delta: float) -> void:
	boss.movement.face_direction(aim_direction(), delta, 0.6)
	if not _blasted and elapsed >= data.phase2_transition_duration * BLAST_FRACTION:
		_blasted = true
		boss.push_players_away(data.phase2_pushback_force, data.phase2_pushback_radius)
	if elapsed >= data.phase2_transition_duration:
		state_machine.transition_to(&"P2_VacuumPull_Loop")
