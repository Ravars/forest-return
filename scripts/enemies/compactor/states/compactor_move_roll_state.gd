class_name CompactorMoveRollState
extends EnemyState
## Code-driven pack pursuit. Fans around the player and transitions to Attack_Telegraph in leap range.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Roll", 0.08)


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	if not compactor.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	if compactor.ai.should_start_spit():
		state_machine.transition_to(&"Scrap_Spit")
		return

	var scrap := compactor.ai.find_scrap()
	if scrap != null:
		var to_scrap := scrap.global_position - compactor.global_position
		to_scrap.y = 0.0
		if to_scrap.length() < 0.75:
			state_machine.transition_to(&"Scrap_Feast", {"pile": scrap})
			return
		var steer := (to_scrap.normalized() + compactor.movement.compute_cover_avoidance()).normalized()
		compactor.movement.set_move_direction(steer)
		compactor.movement.face_direction(steer, delta)
		return

	if not compactor.is_crammed and compactor.ai.should_start_leap_bite():
		state_machine.transition_to(&"Attack_Telegraph")
		return

	var move_dir := compactor.ai.compute_pursuit_direction()
	compactor.movement.set_move_direction(move_dir)
	# Prowling and backing off keep the jaws on the player.
	var facing := move_dir
	if compactor.sensor.get_distance_to_target() < compactor.pack_data.circle_radius * 1.25:
		facing = compactor.sensor.get_direction_to_target()
	compactor.movement.face_direction(facing, delta)
