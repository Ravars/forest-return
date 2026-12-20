class_name VialHaulerIdleState
extends EnemyState
## Reverse-jointed ready stance cradling a glowing chemical flask.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.12)


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	if hauler.ai.should_pursue():
		if hauler.is_rack_broken:
			state_machine.transition_to(&"Panic_Run")
		else:
			state_machine.transition_to(&"Move_Strut")
		return
	if hauler.sensor.has_valid_target():
		hauler.movement.face_direction(hauler.sensor.get_direction_to_target(), delta)
