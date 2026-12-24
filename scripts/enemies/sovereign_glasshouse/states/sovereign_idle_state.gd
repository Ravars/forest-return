class_name SovereignIdleState
extends SovereignState
## Turns on the spot after the player and waits for the next attack.


const TURN_DEGREES := 18.0


func _begin(_context: Dictionary) -> void:
	boss.anim_controller.play(&"Idle", 0.2)


func _tick(delta: float) -> void:
	var aim := aim_direction()
	var off := rad_to_deg(boss.movement.get_forward().angle_to(aim))
	boss.anim_controller.play(&"Turn_Step" if off > TURN_DEGREES else &"Idle", 0.2)
	boss.turn_towards(aim, delta, 2.2)
	var attack := boss.ai.choose_next_attack()
	if attack != &"":
		state_machine.transition_to(attack)
