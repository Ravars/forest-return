class_name ValveMonkWheelSpinState
extends EnemyState
## The wheel runs free and the monk hangs dizzy under it: its opening. Longer when it was turned back.

var _remaining: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var monk := enemy as ValveMonkEnemy
	_remaining = monk.monk_data.spin_duration_turned if context.get("turned", false) else monk.monk_data.spin_duration
	monk.movement.stop_horizontal()
	monk.health.damage_multiplier = monk.monk_data.spin_damage_multiplier
	monk.anim_controller.play(&"Wheel_Spin", 0.1)


func exit() -> void:
	var monk := enemy as ValveMonkEnemy
	monk.health.damage_multiplier = 1.0
	monk.start_attack_cooldown(monk.monk_data.cast_cooldown)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Walk")
