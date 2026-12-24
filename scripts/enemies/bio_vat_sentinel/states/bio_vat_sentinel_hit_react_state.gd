class_name BioVatSentinelHitReactState
extends EnemyState
## A short jolt; a heavy hit also shoves it.

var _left: float = 0.0


func enter(context: Dictionary = {}) -> void:
	_left = enemy.stats.hit_react_duration
	enemy.movement.stop_horizontal()
	if context.get("heavy", false):
		enemy.movement.apply_knockback(context.get("direction", Vector3.ZERO), context.get("force", 4.0))
	enemy.anim_controller.play_scaled_to_duration(&"Hit_React", _left, 0.03, true)


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		state_machine.transition_to(&"Aim_Track")
