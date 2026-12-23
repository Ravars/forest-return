class_name ThumperPylonMoveStompState
extends EnemyState
## Trudges after the player until close enough to plant itself.

const STEP_TIME := 0.32

var _next_step: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_next_step = STEP_TIME
	enemy.anim_controller.play(&"Move_Stomp", 0.12)


func physics_update(delta: float) -> void:
	var pylon := enemy as ThumperPylonEnemy
	if not pylon.ai.should_pursue() or pylon.ai.is_in_reach(false):
		state_machine.transition_to(&"Idle")
		return
	var direction := pylon.ai.compute_walk_direction()
	pylon.movement.set_move_direction(direction)
	pylon.movement.face_direction(direction, delta)
	_next_step -= delta
	if _next_step <= 0.0:
		_next_step = STEP_TIME
		pylon.emit_vfx_event(&"footfall", {})
