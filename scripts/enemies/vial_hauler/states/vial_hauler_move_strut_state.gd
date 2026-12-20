class_name VialHaulerMoveStrutState
extends EnemyState
## Brisk reverse-jointed walker strut maintaining mid-long lobbing range.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_Strut", 0.1)


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	if not hauler.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return
	if hauler.is_rack_broken:
		state_machine.transition_to(&"Panic_Run")
		return
	if hauler.ai.should_retreat():
		state_machine.transition_to(&"Move_Retreat")
		return
	if hauler.ai.should_start_salvo():
		state_machine.transition_to(&"Salvo_Windup")
		return

	var move_dir := hauler.ai.compute_strut_direction()
	hauler.movement.set_move_direction(move_dir)
	var face_dir := hauler.sensor.get_direction_to_target()
	hauler.movement.face_direction(face_dir if face_dir.length_squared() > 0.001 else move_dir, delta)
