class_name CentipedeMoveSlitherWaveState
extends CentipedeState
## Closes in on a weaving path, then circles the player while the next attack is chosen.

const CIRCLE_DISTANCE := 5.2

var _side: float = 1.0


func enter(_context: Dictionary = {}) -> void:
	elapsed = 0.0
	_side = 1.0 if randf() > 0.5 else -1.0
	boss.anim_controller.play(&"Move_SlitherWave", 0.12)


func _tick(delta: float) -> void:
	if not boss.sensor.has_valid_target():
		state_machine.transition_to(&"Idle_CoilBreath")
		return
	var next_attack := boss.ai.choose_next_attack()
	if not next_attack.is_empty():
		state_machine.transition_to(next_attack)
		return
	var to_target := aim_direction()
	var tangent := Vector3(-to_target.z, 0.0, to_target.x) * _side
	var gap := boss.sensor.get_distance_to_target() - CIRCLE_DISTANCE
	var approach := clampf(gap / 2.0, -0.6, 1.0)
	var weave := sin(elapsed * 5.2) * 0.45
	var dir := (to_target * approach + tangent * (1.0 - absf(approach) * 0.75 + weave * maxf(approach, 0.0))).normalized()
	if boss.is_wall_ahead(dir):
		_side = -_side
	boss.movement.set_move_direction(dir, 1.1)
	# The head keeps an eye on the player while the body circles.
	boss.movement.face_direction((dir + to_target * 0.9).normalized(), delta, 1.35)
