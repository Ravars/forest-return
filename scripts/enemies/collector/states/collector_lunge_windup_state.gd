class_name CollectorLungeWindupState
extends CollectorState
## The saw goes back and a lane shows where it will land. It can lunge again before it gets stuck, the next ones sooner.

const LENGTH := 8.5
const WIDTH := 1.9
const WARNING := 0.8
const WARNING_AGAIN := 0.48

var _warning: float = WARNING


func _begin(context: Dictionary) -> void:
	collector.begin_attack(name)
	var first: bool = context.get("first", false)
	if first:
		collector.lunges_left = 1 + int(collector.stage >= 2) + int(collector.enraged)
	_warning = WARNING if first else WARNING_AGAIN
	collector.lunge_direction = collector.aim()
	collector.movement.face_direction(collector.lunge_direction, 1.0, 100.0)
	collector.anim_controller.play_scaled_to_duration(&"Lunge_Windup", _warning, 0.08, true)
	warn_lane(ground(), collector.lunge_direction, LENGTH + 0.8, WIDTH, _warning)


func _tick(_delta: float) -> void:
	if elapsed >= _warning:
		state_machine.transition_to(&"Lunge_Dash")
