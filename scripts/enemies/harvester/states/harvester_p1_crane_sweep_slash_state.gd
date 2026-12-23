class_name HarvesterP1CraneSweepSlashState
extends HarvesterState
## Wide crane slash. From Phase 2 on an intact crane follows up with a backhand.

const CLIP := &"P1_CraneSweep_Slash"
const CLIP_LENGTH := 0.90
## Moment of the clip whose pose the backhand starts from.
const CHAIN_TIME := 0.54

var _struck: bool = false


func _begin(_context: Dictionary) -> void:
	_struck = false
	boss.anim_controller.play(CLIP, 0.0, 1.0, true)


func exit() -> void:
	boss.crane_sweep_hitbox.deactivate()


func _tick(_delta: float) -> void:
	if not _struck and elapsed >= data.crane_sweep_hitbox_start:
		_struck = true
		boss.crane_sweep_hitbox.activate(make_hit(data.crane_sweep_damage, data.crane_sweep_knockback))
	if boss.crane_sweep_hitbox.is_active() and elapsed >= data.crane_sweep_hitbox_end:
		boss.crane_sweep_hitbox.deactivate()

	if elapsed >= CHAIN_TIME and boss.current_phase >= 2 and boss.is_part_intact(HarvesterBoss.PART_CRANE):
		state_machine.transition_to(&"P1_CraneSweep_Reverse")
	elif elapsed >= CLIP_LENGTH:
		boss.finish_attack()
