class_name NightCereusWalkState
extends EnemyState
## Walks, shut, to the spot where the shade will fall.

const ARRIVED := 0.35

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	(enemy as NightCereusEnemy).set_closed(true)
	enemy.anim_controller.play(&"Walk", 0.1)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var cereus := enemy as NightCereusEnemy
	_elapsed += delta
	if not cereus.is_engaged() or (not cereus.is_spot_good() and not cereus.find_spot()):
		state_machine.transition_to(&"Idle_Closed")
		return
	var way := cereus.spot - cereus.global_position
	way.y = 0.0
	if way.length() <= ARRIVED:
		cereus.forget_given_up()
		state_machine.transition_to(&"Idle_Closed")
		return
	if _elapsed >= cereus.cereus_data.seek_timeout:
		cereus.give_up_spot()
		state_machine.transition_to(&"Idle_Closed")
		return
	var direction := way.normalized()
	# Close by, the cover it wants to stand behind would count as in the way.
	if way.length() > 2.0:
		direction += cereus.movement.compute_pack_separation()
	cereus.movement.set_move_direction(direction)
	cereus.movement.face_direction(direction, delta)
