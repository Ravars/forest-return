class_name SovereignSolarRotorState
extends SovereignState
## Last phase: beams turn around the open throne like the arms of a mill. Walk with them or dash through.


const COOLDOWN := 17.0
const CLIP_DEGREES_PER_SECOND := 60.0

var _spinning: bool = false
var _side: float = 1.0
var _forward: Vector3 = Vector3.FORWARD
var _burned: Dictionary = {}


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Solar_Rotor", COOLDOWN)
	_spinning = false
	_side = 1.0 if randf() < 0.5 else -1.0
	_burned.clear()
	# The players start midway between two arms.
	_forward = aim_direction().rotated(Vector3.UP, PI / float(data.rotor_arms))
	boss.anim_controller.play_scaled_to_duration(&"Rotor_Charge", data.rotor_charge, 0.12, true)


func exit() -> void:
	boss.vfx.clear_light()


func _tick(delta: float) -> void:
	boss.turn_towards(_forward, delta, 7.0)
	if not _spinning:
		boss.vfx.warn_beams(boss.trace_light(boss.get_spokes(_forward, data.rotor_arms)), data.beam_half_width, elapsed / data.rotor_charge)
		boss.vfx.show_turn_arrow(_side)
		if elapsed >= data.rotor_charge:
			_spinning = true
			boss.vfx.clear_light()
			elapsed = 0.0
			boss.anim_controller.play(&"Rotor_Spin_L" if _side > 0.0 else &"Rotor_Spin_R", 0.05, data.rotor_degrees_per_second / CLIP_DEGREES_PER_SECOND, true)
		return
	var angle := deg_to_rad(data.rotor_degrees_per_second) * elapsed * _side
	var light := boss.trace_light(boss.get_spokes(_forward.rotated(Vector3.UP, angle), data.rotor_arms))
	boss.vfx.show_beams(light, data.beam_half_width)
	boss.burn(light, data.beam_half_width, _burned, data.rotor_damage, 0.9)
	if elapsed >= data.rotor_duration:
		boss.finish_attack()
