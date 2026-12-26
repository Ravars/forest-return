class_name SaguaroBruiserWalkState
extends EnemyState
## Stomps up to the player.

func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Walk", 0.12)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var bruiser := enemy as SaguaroBruiserEnemy
	if not bruiser.sensor.is_aggroed or not bruiser.sensor.has_valid_target() \
			or bruiser.sensor.get_distance_to_target() <= bruiser.bruiser_data.trigger_range * 0.7:
		state_machine.transition_to(&"Idle")
		return
	var attack := bruiser.choose_attack()
	if attack != &"":
		state_machine.transition_to(StringName(attack + "_Windup"))
		return
	var direction := bruiser.sensor.get_direction_to_target()
	bruiser.movement.set_move_direction(direction + bruiser.movement.compute_pack_separation())
	bruiser.movement.face_direction(direction, delta)
