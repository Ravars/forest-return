class_name MirrorLilyMirrorHoldState
extends EnemyState
## Holds the glass where it bends the sniper's shot onto the player. Alone, it gets ready to glare.

const PATIENCE := 0.7

var _bad_for: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_bad_for = 0.0
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Mirror_Hold", 0.18)


func physics_update(delta: float) -> void:
	var lily := enemy as MirrorLilyEnemy
	lily.movement.stop_horizontal()
	if not lily.ai.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	var data := lily.lily_data
	var shooter := lily.ai.find_partner()
	if shooter == null:
		lily.turn_towards(lily.sensor.get_direction_to_target(), data.turn_rate * delta)
	elif not shooter.is_aiming() or shooter.bank != lily:
		lily.turn_towards(lily.ai.get_bank_normal(shooter), data.turn_rate * delta)
	else:
		# Slows down together with the sniper's laser, and stands still once that has locked.
		var rate := lerpf(data.turn_rate, data.turn_rate_locked, sqrt(shooter.aim_progress))
		if shooter.aim_progress < 1.0:
			lily.turn_towards(lily.ai.get_bank_normal(shooter), rate * delta)
		return
	if lily.ai.should_start_glare():
		state_machine.transition_to(&"Flash_Windup")
		return
	_bad_for = 0.0 if lily.ai.is_spot_good() else _bad_for + delta
	if _bad_for >= PATIENCE:
		state_machine.transition_to(&"Drift_Move")
