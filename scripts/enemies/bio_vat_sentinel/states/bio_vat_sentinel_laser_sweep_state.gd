class_name BioVatSentinelLaserSweepState
extends EnemyState
## Swings the beam across the fan it drew. Everyone in it is hit once.

var _elapsed: float = 0.0
var _burned: Dictionary = {}


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	_elapsed = 0.0
	_burned.clear()
	sentinel.movement.halt_immediately()
	sentinel.anim_controller.play_scaled_to_duration(&"Laser_Sweep_L" if sentinel.sweep_side > 0.0 else &"Laser_Sweep_R", sentinel.sentinel_data.sweep_duration, 0.03, true)
	sentinel.emit_vfx_event(&"beam_start")
	sentinel.beam_started.emit(sentinel.sweep_side)


func exit() -> void:
	(enemy as BioVatSentinelEnemy).vfx.hide_all()


func physics_update(delta: float) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	var data := sentinel.sentinel_data
	_elapsed += delta
	sentinel.movement.stop_horizontal()
	var t := clampf(_elapsed / data.sweep_duration, 0.0, 1.0)
	var beam := sentinel.trace_beam(sentinel.get_sweep_yaw(t))
	sentinel.vfx.show_beam(beam, t)
	GlassLight.burn(sentinel, beam, data.beam_half_width, _burned, data.beam_damage, data.beam_enemy_damage, data.turned_damage, data.sweep_duration + 1.0)
	if t >= 1.0:
		state_machine.transition_to(&"Laser_Cooldown")
