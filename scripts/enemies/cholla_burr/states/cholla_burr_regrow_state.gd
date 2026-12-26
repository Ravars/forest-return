class_name ChollaBurrRegrowState
extends EnemyState
## Out of burrs: stands still and grows three new ones. Its opening.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var cholla := enemy as ChollaBurrEnemy
	_remaining = cholla.burr_data.regrow_duration
	cholla.movement.stop_horizontal()
	cholla.anim_controller.play_scaled_to_duration(&"Regrow", _remaining, 0.05, true)
	cholla.show_burrs(cholla.burr_data.burr_count)
	cholla.health.damage_multiplier = cholla.burr_data.regrow_damage_multiplier


func exit() -> void:
	var cholla := enemy as ChollaBurrEnemy
	cholla.health.damage_multiplier = 1.0
	if cholla.health.is_dead:
		return
	cholla.burrs = cholla.burr_data.burr_count
	cholla.emit_vfx_event(&"regrown", {})


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Scuttle")
