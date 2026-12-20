class_name SapSiphonMoveGlideState
extends EnemyState
## Sleek banking glide following frontline allies to enter tether range.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Glide", 0.12)


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	if not siphon.ai.is_active_combat():
		state_machine.transition_to(&"Idle_Hover")
		return

	if siphon.ai.should_flee_from_player():
		state_machine.transition_to(&"Move_Flee")
		return

	var ally := siphon.ai.find_best_ally_to_tether()
	if ally != null and siphon.ai.can_start_tether_on(ally):
		state_machine.transition_to(&"Tether_Windup", {"ally": ally})
		return

	var move_dir := siphon.ai.compute_glide_direction(ally)
	if move_dir.length_squared() < 0.001:
		state_machine.transition_to(&"Idle_Hover")
		return

	siphon.movement.set_move_direction(move_dir, siphon.get_speed_multiplier())
	siphon.movement.face_direction(move_dir, delta)
