class_name CentipedeTailPincerSweepState
extends CentipedeState
## Full-circle tail whip. From phase 2 a second whip follows while stepping towards the player,
## unless the rear armour plate has been broken.

const CLIP := &"TailPincer_Sweep"
const CLIP_STRIKE := 0.34
const RECOVERY := 0.52

var _is_follow_up: bool = false
var _struck: bool = false


func _begin(context: Dictionary) -> void:
	_struck = false
	_is_follow_up = context.get("follow_up", false)
	var windup: float = phase_value(data.tail_windup)
	if not _is_follow_up:
		boss.ai.begin_attack(name, data.tail_cooldown)
	boss.play_windup(CLIP, CLIP_STRIKE, windup)


func exit() -> void:
	boss.tail_sweep_hitbox.deactivate()


func _tick(delta: float) -> void:
	var windup := boss.attack_windup
	if elapsed < windup:
		boss.movement.face_direction(aim_direction(), delta, 1.4)
		if _is_follow_up and boss.sensor.get_distance_to_target() > 2.4:
			boss.movement.set_move_direction(aim_direction(), data.tail_follow_up_step_speed / boss.stats.move_speed, 4.0)
		else:
			boss.movement.stop_horizontal()
		return

	if not _struck:
		_struck = true
		boss.movement.halt_immediately()
		boss.play_strike(CLIP)
		# No fixed direction: the whip throws players outwards.
		boss.tail_sweep_hitbox.activate(HitData.create(data.tail_damage, HitData.HitStrength.MID, 8.5, Vector3.ZERO, boss))
	var since := elapsed - windup
	if since >= data.tail_active_time:
		boss.tail_sweep_hitbox.deactivate()
	if since < RECOVERY:
		return
	if not _is_follow_up and boss.current_phase >= 2 and boss.is_plate_intact(ConduitCentipedeBoss.REAR_PLATE):
		state_machine.transition_to(name, {"follow_up": true}, true)
	else:
		boss.finish_attack()
