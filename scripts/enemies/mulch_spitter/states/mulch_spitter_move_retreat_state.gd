class_name MulchSpitterMoveRetreatState
extends EnemyState
## Aerial backpedaling when player closes distance (HP > 50%).
## Keeps LED face aimed at the player while retreating to safe distance.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Retreat", 0.08)


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	if spitter.is_dome_broken:
		state_machine.transition_to(&"Move_GroundedHobble")
		return
	if not spitter.ai.should_pursue():
		state_machine.transition_to(&"Idle_Hover")
		return

	var dist := spitter.sensor.get_distance_to_target()
	if dist >= spitter.lob_attack.optimal_min_range:
		if spitter.ai.should_start_lob():
			state_machine.transition_to(&"Attack_Windup")
		else:
			state_machine.transition_to(&"Move_Glide")
		return

	var to_target := spitter.sensor.get_direction_to_target()
	var away := -to_target + spitter.movement.compute_pack_separation()
	away.y = 0.0
	spitter.movement.set_move_direction(away, spitter.lob_attack.retreat_speed_multiplier)
	spitter.movement.face_direction(to_target, delta)
