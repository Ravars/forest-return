class_name CentipedeSegmentBreakRecoilState
extends EnemyState

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	boss.deactivate_all_attack_hitboxes()
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(&"SegmentBreak_Recoil", boss.boss_data.segment_break_recoil_duration, 0.04, true)


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.segment_break_recoil_duration:
		state_machine.transition_to(&"Idle_CoilBreath")
