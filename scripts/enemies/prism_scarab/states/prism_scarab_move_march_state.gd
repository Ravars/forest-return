class_name PrismScarabMoveMarchState
extends EnemyState
## Trundles up to the player, shell shut, and opens it when close enough.

const STOP_DISTANCE := 2.2


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Move_March", 0.15)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var scarab := enemy as PrismScarabEnemy
	if not scarab.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	var distance := scarab.sensor.get_distance_to_target()
	if scarab.is_attack_ready() and distance <= scarab.scarab_data.trigger_distance:
		state_machine.transition_to(&"Prism_Open")
		return
	var heading := scarab.sensor.get_direction_to_target()
	if distance > STOP_DISTANCE:
		scarab.anim_controller.play(&"Move_March", 0.15)
		scarab.movement.set_move_direction(heading)
		scarab.movement.set_move_direction(heading + scarab.movement.compute_pack_separation())
	else:
		scarab.anim_controller.play(&"Idle", 0.2)
		scarab.movement.stop_horizontal()
	scarab.movement.face_direction(heading, delta)
