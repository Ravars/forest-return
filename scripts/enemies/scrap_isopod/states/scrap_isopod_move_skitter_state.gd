class_name ScrapIsopodMoveSkitterState
extends EnemyState
## Unarmored pursuit. Transitions to Curl_Enter when inside attack range & cooldown ready.


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.set_armored_curl(false)
	isopod.anim_controller.play(&"Move_Skitter", 0.08)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	if not isopod.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	if isopod.ai.should_start_slam():
		state_machine.transition_to(&"Slam_Windup")
		return

	if isopod.ai.should_start_curl():
		state_machine.transition_to(&"Curl_Enter")
		return

	var move_dir := isopod.ai.compute_skitter_direction()
	isopod.movement.set_move_direction(move_dir)
	isopod.movement.face_direction(move_dir, delta)
