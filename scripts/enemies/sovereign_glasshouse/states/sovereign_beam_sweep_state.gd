class_name SovereignBeamSweepState
extends SovereignState
## Draws a fan on the floor, then drags the beam across it. Later phases swing it back again.


enum Step { CHARGE, SWEEP, TURNAROUND }

const COOLDOWN := 6.0

var _step: Step = Step.CHARGE
var _step_time: float = 0.0
var _side: float = 1.0
var _passes_left: int = 1
var _forward: Vector3 = Vector3.FORWARD
var _burned: Dictionary = {}


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Beam_Sweep", COOLDOWN)
	_side = 1.0 if randf() < 0.5 else -1.0
	_passes_left = phase_value(data.beam_passes)
	_forward = aim_direction()
	_set_step(Step.CHARGE)
	boss.anim_controller.play_scaled_to_duration(_clip("Charge"), data.beam_charge, 0.12, true)


func exit() -> void:
	boss.vfx.clear_light()


func _tick(delta: float) -> void:
	_step_time += delta
	boss.turn_towards(_forward, delta, 9.0)
	match _step:
		Step.CHARGE, Step.TURNAROUND:
			var wait := data.beam_charge if _step == Step.CHARGE else data.beam_turnaround
			boss.vfx.show_sweep_warning(_forward, _side * _half_arc(), _step_time / wait)
			if _step_time >= wait:
				_burned.clear()
				_set_step(Step.SWEEP)
				boss.anim_controller.play_scaled_to_duration(_clip("Sweep"), phase_value(data.beam_sweep_duration), 0.04, true)
		Step.SWEEP:
			var t := clampf(_step_time / float(phase_value(data.beam_sweep_duration)), 0.0, 1.0)
			var light := boss.trace_light([_forward.rotated(Vector3.UP, _side * _half_arc() * (1.0 - 2.0 * t))])
			boss.vfx.show_beams(light, data.beam_half_width)
			boss.vfx.set_sweep_head(t)
			boss.burn(light, data.beam_half_width, _burned, data.beam_damage, 10.0)
			if t < 1.0:
				return
			_passes_left -= 1
			boss.vfx.clear_light()
			if _passes_left <= 0:
				boss.finish_attack()
				return
			_side = -_side
			_set_step(Step.TURNAROUND)


func _set_step(step: Step) -> void:
	_step = step
	_step_time = 0.0


func _half_arc() -> float:
	return deg_to_rad(data.beam_half_arc_degrees)


func _clip(part: String) -> StringName:
	return StringName("Beam_%s_%s" % [part, "L" if _side > 0.0 else "R"])
