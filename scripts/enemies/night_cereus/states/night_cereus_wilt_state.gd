class_name NightCereusWiltState
extends EnemyState
## Noon caught it in the open: helpless, and every hit hurts more.

const FOLD := 0.5

var _elapsed: float = 0.0
var _hanging: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var cereus := enemy as NightCereusEnemy
	_elapsed = 0.0
	_hanging = false
	cereus.set_closed(false, cereus.cereus_data.wilt_damage_multiplier)
	cereus.movement.halt_immediately()
	cereus.anim_controller.play_scaled_to_duration(&"Wilt_In", FOLD, 0.05, true)
	cereus.emit_vfx_event(&"wilt", {})


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _hanging and _elapsed >= FOLD:
		_hanging = true
		enemy.anim_controller.play(&"Wilt", 0.1)
	if _elapsed >= (enemy as NightCereusEnemy).cereus_data.wilt_duration:
		state_machine.transition_to(&"Idle_Closed")
