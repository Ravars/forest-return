class_name ThumperPylonIdleState
extends EnemyState
## Stands and looks around. Also where it waits for its turn between beats.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.12)


func physics_update(delta: float) -> void:
	var pylon := enemy as ThumperPylonEnemy
	if not pylon.ai.should_pursue():
		return
	pylon.movement.face_direction(pylon.sensor.get_direction_to_target(), delta)
	if not pylon.ai.is_in_reach(true):
		state_machine.transition_to(&"Move_Stomp")
	elif pylon.is_attack_ready() and pylon.ai.is_our_turn():
		state_machine.transition_to(&"Slam_HoistWindup")
