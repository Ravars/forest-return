class_name ValveMonkValveReverseState
extends EnemyState
## Dragged round by its own wheel while the vents replay in gold.


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var monk := enemy as ValveMonkEnemy
	monk.movement.halt_immediately()
	monk.health.damage_multiplier = monk.monk_data.spin_damage_multiplier
	monk.anim_controller.play(&"Valve_Reverse", 0.05)


func exit() -> void:
	enemy.health.damage_multiplier = 1.0


func physics_update(_delta: float) -> void:
	if not (enemy as ValveMonkEnemy).has_open_sequence():
		state_machine.transition_to(&"Wheel_Spin", {"turned": true})
