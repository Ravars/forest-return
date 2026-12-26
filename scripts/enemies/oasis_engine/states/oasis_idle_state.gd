class_name OasisIdleState
extends OasisState
## Pumps, turns after the player and waits for the next attack.


func _begin(_context: Dictionary) -> void:
	boss.anim_controller.play(&"Idle", 0.25)


func _tick(delta: float) -> void:
	boss.turn_towards(aim_direction(), delta, 2.0)
	var attack := boss.ai.choose_next_attack()
	if attack != &"":
		state_machine.transition_to(attack)
