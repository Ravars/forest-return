class_name BioVatSentinelLaserChargeState
extends EnemyState
## Braces and draws the whole swing on the floor. A heavy hit still knocks it out of this.

var _left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	_left = sentinel.sentinel_data.charge_duration
	sentinel.sweep_side = 1.0 if randf() < 0.5 else -1.0
	sentinel.note_charge()
	sentinel.movement.halt_immediately()
	sentinel.anim_controller.play_scaled_to_duration(&"Laser_Charge_L" if sentinel.sweep_side > 0.0 else &"Laser_Charge_R", _left, 0.08, true)


func exit() -> void:
	(enemy as BioVatSentinelEnemy).vfx.painter.clear()
	if _left > 0.0:
		(enemy as BioVatSentinelEnemy).vfx.hide_all()
		enemy.start_attack_cooldown((enemy as BioVatSentinelEnemy).sentinel_data.beam_cooldown * 0.6)


func physics_update(delta: float) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	var data := sentinel.sentinel_data
	_left -= delta
	sentinel.movement.stop_horizontal()
	var locked := _left <= data.lock_time
	if not locked and sentinel.sensor.has_valid_target():
		sentinel.turn_towards(sentinel.sensor.get_direction_to_target(), data.charge_turn_rate * delta)
	sentinel.vfx.show_charge(clampf(1.0 - _left / data.charge_duration, 0.0, 1.0), locked)
	if _left <= 0.0:
		state_machine.transition_to(&"Laser_Sweep")
