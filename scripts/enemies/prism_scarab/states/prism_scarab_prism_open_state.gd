class_name PrismScarabPrismOpenState
extends EnemyState
## Lifts its wing cases. The cross is drawn on the floor and already creeps the way it will spin.

const CREEP := 0.25

var _left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var scarab := enemy as PrismScarabEnemy
	_left = scarab.scarab_data.open_windup
	scarab.open_prism()
	scarab.movement.halt_immediately()
	scarab.anim_controller.play_scaled_to_duration(&"PrismOpen_Windup", _left, 0.08, true)


func exit() -> void:
	(enemy as PrismScarabEnemy).vfx.painter.clear()
	if _left > 0.0:
		(enemy as PrismScarabEnemy).close_prism()


func physics_update(delta: float) -> void:
	var scarab := enemy as PrismScarabEnemy
	_left -= delta
	scarab.movement.stop_horizontal()
	scarab.spin(delta, CREEP)
	scarab.vfx.show_warning(clampf(1.0 - _left / scarab.scarab_data.open_windup, 0.0, 1.0))
	if _left <= 0.0:
		state_machine.transition_to(&"Prism_Burst")
