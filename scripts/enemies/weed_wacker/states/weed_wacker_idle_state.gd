class_name WeedWackerIdleState
extends EnemyState
## Ready / Scan state. Allows additive Hit_React flinch.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.1)


func physics_update(_delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	if ww.ai.should_start_spin():
		state_machine.transition_to(&"Spin_Windup")
		return
	if ww.ai.should_start_charge():
		state_machine.transition_to(&"Charge_Windup")
		return
	if ww.ai.should_pursue():
		state_machine.transition_to(&"Move_Walk")
