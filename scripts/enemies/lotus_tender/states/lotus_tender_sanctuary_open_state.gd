class_name LotusTenderSanctuaryOpenState
extends EnemyState
## Plants its feet and unfolds: the ring grows to its full size, but does nothing yet.

var _left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var tender := enemy as LotusTenderEnemy
	_left = tender.tender_data.open_windup
	tender.movement.halt_immediately()
	tender.vfx.open_ring(true)
	tender.anim_controller.play_scaled_to_duration(&"Sanctuary_OpenWindup", _left, 0.08, true)


func exit() -> void:
	(enemy as LotusTenderEnemy).vfx.open_ring(false)


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		state_machine.transition_to(&"Sanctuary_Channel")
