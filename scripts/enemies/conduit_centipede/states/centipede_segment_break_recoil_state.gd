class_name CentipedeSegmentBreakRecoilState
extends CentipedeState
## Convulsion after losing a plate. Context "duration" stretches it (shield break, frenzy roar).

var _duration: float = 0.0


func _begin(context: Dictionary) -> void:
	_duration = context.get("duration", data.segment_break_recoil_duration)
	boss.deactivate_all_attack_hitboxes()
	boss.anim_controller.play_scaled_to_duration(&"SegmentBreak_Recoil", _duration, 0.04, true)


func _tick(_delta: float) -> void:
	if elapsed >= _duration:
		boss.start_state_delay(0.25)
		state_machine.transition_to(&"Idle_CoilBreath")
