extends EnemyState
## Rears back, then punches the wall forwards. The amber lane is exactly what gets hit.

var aegis: AegisCanisterEnemy
var _elapsed: float = 0.0
var _released: bool = false


func enter(_context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	_elapsed = 0.0
	_released = false
	aegis.movement.halt_immediately()
	aegis.anim_controller.play_scaled_to_duration(&"Shield_Pulse", aegis.guard_data.pulse_duration, 0.06, true)
	aegis.show_pulse_telegraph()


func exit() -> void:
	aegis.barrier.set_charge(0.0)
	aegis.pulse_cooldown_remaining = aegis.guard_data.pulse_cooldown


func physics_update(delta: float) -> void:
	_elapsed += delta
	aegis.movement.stop_horizontal()
	if not _released:
		aegis.barrier.set_charge(clampf(_elapsed / aegis.guard_data.pulse_windup, 0.0, 1.0))
		if _elapsed >= aegis.guard_data.pulse_windup:
			_released = true
			aegis.barrier.set_charge(0.0)
			aegis.release_pulse()
	if _elapsed >= aegis.guard_data.pulse_duration:
		aegis.start_state_delay()
		state_machine.transition_to(&"Idle")


## Light flank hits do not cancel the shove; heavy ones are routed to the guard-break.
func on_hit_received(hit_data: HitData) -> bool:
	return not hit_data.is_heavy()
