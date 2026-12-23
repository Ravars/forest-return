class_name HarvesterTreadChargeState
extends HarvesterState
## Revs the treads, then rams along a marked lane. Running into a wall or pillar knocks it silly.

enum Step { WINDUP, RUN }

const WINDUP_CLIP := &"Tread_Charge_Windup"
const WINDUP_CLIP_LENGTH := 0.80
const CHAIN_WINDUP_SCALE := 0.7

var _step: Step = Step.WINDUP
var _charges_left: int = 0
var _travelled: float = 0.0
var _locked: bool = false


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Tread_Charge", data.charge_cooldown)
	_charges_left = phase_value(data.charge_count)
	_start_windup(data.charge_windup)


func exit() -> void:
	boss.ram_hitbox.deactivate()
	boss.set_player_body_passthrough(false)


func _start_windup(windup: float) -> void:
	_step = Step.WINDUP
	_locked = false
	_charges_left -= 1
	elapsed = 0.0
	boss.movement.halt_immediately()
	boss.play_windup(WINDUP_CLIP, WINDUP_CLIP_LENGTH, windup)


func _tick(delta: float) -> void:
	if _step == Step.WINDUP:
		if elapsed < boss.attack_windup * data.charge_track_fraction:
			boss.movement.face_direction(aim_direction(), delta, 2.4)
		elif not _locked:
			_locked = true
			boss.charge_direction = boss.movement.get_forward()
			boss.charge_length = data.charge_distance
			boss.vfx.show_charge_lane(boss.attack_windup - elapsed)
		if elapsed >= boss.attack_windup:
			_start_run()
		return

	boss.movement.set_move_direction(boss.charge_direction, data.charge_speed / maxf(boss.stats.move_speed, 0.1), 9.0)
	_travelled += Vector2(boss.velocity.x, boss.velocity.z).length() * delta
	if boss.is_wall_ahead(boss.charge_direction) or (elapsed > 0.1 and boss.movement.has_hit_wall_along(boss.charge_direction)):
		state_machine.transition_to(&"Wall_Crash")
	elif _travelled >= boss.charge_length or elapsed > 2.5:
		_end_run()


func _start_run() -> void:
	_step = Step.RUN
	_travelled = 0.0
	elapsed = 0.0
	boss.set_player_body_passthrough(true)
	boss.anim_controller.play(&"Tread_Charge", 0.05, 1.0, true)
	boss.ram_hitbox.activate(make_hit(data.charge_damage, data.charge_knockback, boss.charge_direction))


func _end_run() -> void:
	boss.ram_hitbox.deactivate()
	if _charges_left > 0 and boss.sensor.has_valid_target():
		_start_windup(data.charge_windup * CHAIN_WINDUP_SCALE)
	else:
		boss.finish_attack()
