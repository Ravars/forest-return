class_name SaguaroBruiserIdleState
extends EnemyState
## Stands with its guard up.

func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.15)


func physics_update(delta: float) -> void:
	var bruiser := enemy as SaguaroBruiserEnemy
	if not bruiser.sensor.is_aggroed or not bruiser.sensor.has_valid_target():
		return
	bruiser.movement.face_direction(bruiser.sensor.get_direction_to_target(), delta)
	var attack := bruiser.choose_attack()
	if attack != &"":
		state_machine.transition_to(StringName(attack + "_Windup"))
	elif bruiser.sensor.get_distance_to_target() > bruiser.bruiser_data.trigger_range * 0.85:
		state_machine.transition_to(&"Walk")
