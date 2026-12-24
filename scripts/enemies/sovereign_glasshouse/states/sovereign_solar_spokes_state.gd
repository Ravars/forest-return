class_name SovereignSolarSpokesState
extends SovereignState
## Volleys of beams in every direction at once. Each volley falls in the gaps of the one before.


const COOLDOWN := 11.0

var _volleys_left: int = 0
var _volley_time: float = 0.0
var _forward: Vector3 = Vector3.FORWARD
var _burned: Dictionary = {}


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Solar_Spokes", COOLDOWN)
	_volleys_left = phase_value(data.spoke_volleys)
	_forward = aim_direction()
	_start_volley()


func exit() -> void:
	boss.vfx.clear_light()


func _start_volley() -> void:
	_volley_time = 0.0
	_burned.clear()
	boss.anim_controller.play_scaled_to_duration(&"Rotor_Charge", _warning(), 0.12, true)


func _tick(delta: float) -> void:
	_volley_time += delta
	var light := boss.trace_light(boss.get_spokes(_forward, data.spoke_count))
	if _volley_time < _warning():
		boss.vfx.warn_beams(light, data.spoke_half_width, _volley_time / _warning())
		return
	boss.vfx.show_beams(light, data.spoke_half_width)
	boss.burn(light, data.spoke_half_width, _burned, data.spoke_damage, 10.0)
	if _volley_time < _warning() + data.spoke_burn_time:
		return
	boss.vfx.clear_light()
	_volleys_left -= 1
	if _volleys_left <= 0:
		boss.finish_attack()
		return
	_forward = _forward.rotated(Vector3.UP, PI / float(data.spoke_count))
	_start_volley()


func _warning() -> float:
	return phase_value(data.spoke_warning)
