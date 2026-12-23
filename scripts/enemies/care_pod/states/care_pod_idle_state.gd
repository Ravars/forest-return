class_name CarePodIdleState
extends EnemyState
## Nervous turret idle. Transitions to Hop_Takeoff (proximity/reposition) or Nova_PlantWindup.


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	pod.set_airborne(false)
	pod.movement.stop_horizontal()
	pod.anim_controller.play(&"Idle", 0.1)


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	if not pod.sensor.is_aggroed or not pod.sensor.has_valid_target():
		return

	pod.ai.tick_reposition_timer(delta)
	pod.ai.tick_calm(delta)
	pod.movement.face_direction(pod.sensor.get_direction_to_target(), delta, 0.7)

	if pod.ai.should_evade_hop():
		state_machine.transition_to(&"Hop_Takeoff")
		return

	if pod.ai.should_start_nova():
		state_machine.transition_to(&"Nova_PlantWindup")
