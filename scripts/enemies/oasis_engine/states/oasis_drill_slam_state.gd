class_name OasisDrillSlamState
extends OasisState
## The drill goes down behind it and comes up under the player: the mark follows, holds still, then bursts.
## After the last strike the drill is stuck in the sand, and the pump with it.

enum Step { DOWN, TRACK, LOCK, STUCK, UP }

const COOLDOWN := 9.0
const DOWN_TIME := 0.7
const UP_TIME := 0.6
const FOLLOW := 7.0

var _step: Step = Step.DOWN
var _step_time: float = 0.0
var _left: int = 1
var _at: Vector3 = Vector3.ZERO
var _strike: int = 0


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Drill_Slam", COOLDOWN)
	_left = phase_value(data.drill_strikes)
	_strike = 0
	_set_step(Step.DOWN)
	boss.anim_controller.play(&"Drill_Down", 0.12, 1.0, true)


func exit() -> void:
	boss.vfx.clear_warnings()
	boss.vfx.hide_drill()
	boss.set_damage_override(1.0)


func _tick(delta: float) -> void:
	_step_time += delta
	match _step:
		Step.DOWN:
			boss.turn_towards(aim_direction(), delta, 2.0)
			if _step_time >= DOWN_TIME:
				_track()
		Step.TRACK:
			_at = _at.lerp(boss.predict_player_position(_strike, 0.15), 1.0 - exp(-FOLLOW * delta))
			boss.vfx.move_drill_mark(_at)
			if _step_time >= float(phase_value(data.drill_track_time)):
				_set_step(Step.LOCK)
		Step.LOCK:
			if _step_time >= data.drill_lock_time:
				_burst()
		Step.STUCK:
			if _step_time >= data.drill_stuck_time:
				_set_step(Step.UP)
				boss.set_damage_override(1.0)
				boss.vfx.hide_drill()
				boss.anim_controller.play(&"Drill_Up", 0.08, 1.0, true)
				boss.play_sound("drill_free", 0.0)
		Step.UP:
			if _step_time >= UP_TIME:
				boss.finish_attack()


func _track() -> void:
	_set_step(Step.TRACK)
	_at = boss.predict_player_position(_strike, 0.0)
	boss.vfx.hide_drill()
	boss.vfx.warn_drill(_at, data.drill_radius, float(phase_value(data.drill_track_time)) + data.drill_lock_time)
	boss.anim_controller.play(&"Drill_Loop", 0.06)
	boss.play_sound("drill_rumble", 0.0)


func _burst() -> void:
	boss.vfx.clear_warnings()
	boss.vfx.show_drill(_at)
	boss.play_sound("drill_burst")
	boss.hit_disc(_at, data.drill_radius, data.drill_damage, HitData.HitStrength.HEAVY, 8.0)
	_left -= 1
	_strike += 1
	if _left > 0:
		_track.call_deferred()
		return
	_set_step(Step.STUCK)
	boss.set_damage_override(data.opening_damage_multiplier)
	boss.show_callout("STUCK", OasisEngineBoss.COLOR_GOLD)
	boss.anim_controller.play(&"Drill_Stuck", 0.08)
	boss.play_sound("drill_stuck", 0.0)


func _set_step(step: Step) -> void:
	_step = step
	_step_time = 0.0
