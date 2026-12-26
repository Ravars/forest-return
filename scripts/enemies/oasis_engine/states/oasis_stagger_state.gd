class_name OasisStaggerState
extends OasisState
## Knocked off balance: the best time to hit it.

const FALL_TIME := 0.6
const RISE_TIME := 0.6

var _lying: bool = false
var _rising: bool = false


func _begin(_context: Dictionary) -> void:
	_lying = false
	_rising = false
	boss.set_damage_override(data.stagger_damage_multiplier)
	boss.anim_controller.play(&"Stagger_Fall", 0.05, 1.0, true)


func exit() -> void:
	boss.set_damage_override(1.0)


func _tick(_delta: float) -> void:
	if not _lying and elapsed >= FALL_TIME:
		_lying = true
		boss.anim_controller.play(&"Stagger_Loop", 0.05, 1.0, true)
	if not _rising and elapsed >= data.stagger_duration - RISE_TIME:
		_rising = true
		boss.anim_controller.play(&"Stagger_Rise", 0.08, 1.0, true)
	if elapsed >= data.stagger_duration:
		boss.start_state_delay(0.3)
		state_machine.transition_to(&"Idle")
