class_name BroodHopperIdleState
extends EnemyState


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.12)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	if hopper.ai.should_pursue():
		state_machine.transition_to(&"Move_SmallHop")
		return
	if hopper.sensor.has_valid_target():
		hopper.movement.face_direction(hopper.sensor.get_direction_to_target(), delta)
