extends EnemyState
## The wall flares as it swallows a hit. Brief, and it keeps turning.

const DURATION := 0.36

var aegis: AegisCanisterEnemy
var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	_remaining = DURATION
	aegis.movement.stop_horizontal()
	aegis.anim_controller.play(&"Shield_BlockFlare", 0.04, 1.0, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	aegis.turn_towards(aegis.sensor.get_direction_to_target(), delta)
	if _remaining <= 0.0:
		state_machine.transition_to(&"Shield_Pulse" if aegis.ai.should_pulse() else &"Idle")
