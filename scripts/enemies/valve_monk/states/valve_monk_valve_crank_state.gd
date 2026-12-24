class_name ValveMonkValveCrankState
extends EnemyState
## Cranks until the last vent has blown. This is when a hit on the wheel turns the order round.


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var monk := enemy as ValveMonkEnemy
	monk.movement.halt_immediately()
	monk.anim_controller.play(&"Valve_Crank", 0.06)
	monk.open_sequence()
	monk.emit_vfx_event(&"sequence_opened", {})


func physics_update(_delta: float) -> void:
	if not (enemy as ValveMonkEnemy).has_open_sequence():
		state_machine.transition_to(&"Wheel_Spin")
