class_name PitcherMortarIdleState
extends EnemyState
## Anchored turret idle venting faint chartreuse steam.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.halt_immediately()
	enemy.anim_controller.play(&"Idle", 0.12)


func physics_update(_delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	if not mortar.ai.has_active_target():
		return
	if not mortar.ai.is_aligned_with_target():
		state_machine.transition_to(&"Aim_Turn")
		return
	if mortar.ai.should_start_artillery():
		if mortar.should_use_triple_barrage():
			state_machine.transition_to(&"TripleLob_Barrage")
		else:
			state_machine.transition_to(&"Mortar_ChargeWindup")
