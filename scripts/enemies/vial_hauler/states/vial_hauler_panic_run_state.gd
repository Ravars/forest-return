class_name VialHaulerPanicRunState
extends EnemyState
## Post-Rack-Break frantic empty-rack sprint fleeing away from the player.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Panic_Run", 0.08)


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	if not hauler.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return

	var flee_dir := hauler.ai.compute_retreat_direction()
	hauler.movement.set_move_direction(flee_dir, hauler.salvo_data.panic_speed_multiplier, 1.3)
	hauler.movement.face_direction(flee_dir, delta, 1.4)
