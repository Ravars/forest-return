class_name SapSiphonMoveFleeState
extends EnemyState
## Rapid evasive dart away from the player when approached.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Flee", 0.08)


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	if not siphon.ai.is_active_combat():
		state_machine.transition_to(&"Idle_Hover")
		return

	if siphon.ai.has_reached_safe_flee_distance():
		var ally := siphon.ai.find_best_ally_to_tether()
		if ally != null and siphon.ai.can_start_tether_on(ally):
			state_machine.transition_to(&"Tether_Windup", {"ally": ally})
		elif ally != null:
			state_machine.transition_to(&"Move_Glide")
		else:
			state_machine.transition_to(&"Idle_Hover")
		return

	var flee_dir := siphon.ai.compute_flee_direction()
	var speed_mult := siphon.tether_data.flee_speed_multiplier * siphon.get_speed_multiplier()
	siphon.movement.set_move_direction(flee_dir, speed_mult, 1.3)
	siphon.movement.face_direction(flee_dir, delta)
