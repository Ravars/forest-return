class_name HarvesterIdleState
extends HarvesterState
## Short breather between two attacks of a string. Keeps turning towards the player.

const FOLLOW_DISTANCE := 3.8


func _begin(_context: Dictionary) -> void:
	boss.anim_controller.play(&"Idle", 0.18)


func _tick(delta: float) -> void:
	if not boss.sensor.has_valid_target():
		return
	boss.movement.face_direction(aim_direction(), delta)
	var next_attack := boss.ai.choose_next_attack()
	if not next_attack.is_empty():
		state_machine.transition_to(next_attack)
	elif elapsed >= 0.12 and boss.sensor.get_distance_to_target() > FOLLOW_DISTANCE:
		state_machine.transition_to(&"Move_TreadRoll")
