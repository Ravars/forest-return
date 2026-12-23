class_name HarvesterMoveTreadRollState
extends HarvesterState
## Tank tread advance: it turns on the spot first and only gains speed once it faces the player.

const STOP_DISTANCE := 3.0


func _begin(_context: Dictionary) -> void:
	boss.anim_controller.play(&"Move_TreadRoll", 0.16)


func _tick(delta: float) -> void:
	if not boss.sensor.has_valid_target():
		state_machine.transition_to(&"Idle")
		return
	var next_attack := boss.ai.choose_next_attack()
	if not next_attack.is_empty():
		state_machine.transition_to(next_attack)
		return
	if boss.sensor.get_distance_to_target() < STOP_DISTANCE:
		state_machine.transition_to(&"Idle")
		return
	var dir := aim_direction()
	var forward := boss.movement.get_forward()
	boss.movement.face_direction(dir, delta)
	boss.movement.set_move_direction(forward, clampf(forward.dot(dir) * 1.4 - 0.2, 0.0, 1.0))
