class_name CrateDropperHitReactState
extends EnemyState
## Wobble. Longer when the load was just knocked off; an empty drone then goes on to reload.

var _remaining: float = 0.0


func enter(context: Dictionary = {}) -> void:
	_remaining = enemy.stats.stagger_duration if context.get("jolted", false) else enemy.stats.hit_react_duration
	enemy.movement.stop_horizontal()
	(enemy as CrateDropperEnemy).set_flight_height((enemy as CrateDropperEnemy).drop_data.hover_height)
	enemy.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.0:
		return
	var dropper := enemy as CrateDropperEnemy
	state_machine.transition_to(&"Hover_Move" if dropper.is_loaded and dropper.ai.should_pursue() else &"Idle")
