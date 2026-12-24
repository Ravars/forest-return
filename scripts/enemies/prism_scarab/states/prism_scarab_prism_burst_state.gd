class_name PrismScarabPrismBurstState
extends EnemyState
## Turns the cross of light. Walk with it, stay out of reach, or hit the prism to make it yours.

var _left: float = 0.0
var _burned: Dictionary = {}


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var scarab := enemy as PrismScarabEnemy
	_left = scarab.scarab_data.burst_duration
	_burned.clear()
	scarab.movement.halt_immediately()
	scarab.anim_controller.play(&"PrismBurst_SpinFire", 0.06)
	scarab.emit_vfx_event(&"cross_start")


func exit() -> void:
	var scarab := enemy as PrismScarabEnemy
	scarab.vfx.painter.clear()
	scarab.close_prism()
	scarab.start_attack_cooldown(scarab.scarab_data.burst_cooldown)


func physics_update(delta: float) -> void:
	var scarab := enemy as PrismScarabEnemy
	var data := scarab.scarab_data
	_left -= delta
	scarab.movement.stop_horizontal()
	scarab.spin(delta)
	var arms := scarab.get_cross()
	scarab.vfx.show_cross(arms)
	GlassLight.burn(scarab, arms, data.beam_half_width, _burned, data.beam_damage, 0.0, data.turned_damage, data.burn_interval)
	if _left <= 0.0:
		state_machine.transition_to(&"Prism_Close")
