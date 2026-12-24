class_name BioVatSentinelLaserCooldownState
extends EnemyState
## Lifts its lid and vents steam. A heavy hit now breaks the vat at once.

var _left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	_left = sentinel.sentinel_data.vent_duration * sentinel.get_rest_scale()
	sentinel.movement.halt_immediately()
	sentinel.health.damage_multiplier = sentinel.sentinel_data.vent_damage_multiplier
	sentinel.anim_controller.play_scaled_to_duration(&"Laser_Cooldown", _left, 0.06, true)
	sentinel.start_attack_cooldown(_left + sentinel.sentinel_data.beam_cooldown * sentinel.get_rest_scale())


func exit() -> void:
	enemy.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		state_machine.transition_to(&"Aim_Track")
