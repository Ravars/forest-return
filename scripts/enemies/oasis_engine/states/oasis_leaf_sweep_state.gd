class_name OasisLeafSweepState
extends OasisState
## A leaf goes round the whole front at knee height. In the rain it sweeps twice, and the second leaf sinks.

enum Step { WINDUP, SWEEP }

const COOLDOWN := 4.0
## The part of the clip in which the leaf really travels.
const CLIP_TRAVEL := 0.6
## How much wider than its middle line the leaf hits, in metres.
const LEAF_HALF_WIDTH := 0.6

var _step: Step = Step.WINDUP
var _step_time: float = 0.0
var _side: float = 1.0
var _left: int = 1
var _forward: Vector3 = Vector3.FORWARD
var _hit: Array[Node3D] = []


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Leaf_Sweep", COOLDOWN)
	# The leaf farther from the player starts, so there is time to leave.
	_side = 1.0 if boss.movement.get_forward().signed_angle_to(aim_direction(), Vector3.UP) <= 0.0 else -1.0
	_left = phase_value(data.sweeps)
	_wind_up()


func exit() -> void:
	boss.vfx.clear_fan()


func _wind_up() -> void:
	_step = Step.WINDUP
	_step_time = 0.0
	_forward = aim_direction()
	boss.anim_controller.play_scaled_to_duration(side_clip("Sweep_Windup", _side), _windup(), 0.15, true)
	boss.play_sound("leaf_windup", 0.0)


func _tick(delta: float) -> void:
	_step_time += delta
	boss.turn_towards(_forward, delta, 9.0)
	if _step == Step.WINDUP:
		boss.vfx.show_fan(_forward, _angle(0.0), _angle(1.0), data.leaf_reach, _step_time / _windup())
		if _step_time >= _windup():
			_step = Step.SWEEP
			_step_time = 0.0
			_hit.clear()
			boss.anim_controller.play(side_clip("Sweep", _side), 0.03, CLIP_TRAVEL / float(phase_value(data.sweep_time)), true)
			boss.play_sound("leaf_sweep")
		return
	var time: float = phase_value(data.sweep_time)
	var before := clampf((_step_time - delta) / time, 0.0, 1.0)
	var now := clampf(_step_time / time, 0.0, 1.0)
	boss.vfx.set_fan_head(now)
	boss.vfx.trail_leaf(_forward.rotated(Vector3.UP, _angle(now)))
	_strike(_angle(before), _angle(now))
	if now < 1.0:
		return
	boss.vfx.clear_fan()
	_left -= 1
	if _left > 0:
		_side = -_side
		_wind_up()
	elif boss.is_raining:
		state_machine.transition_to(&"Leaf_Stuck", {"side": _side, "direction": _forward.rotated(Vector3.UP, _angle(1.0) + _side * 0.3)})
	elif _step_time >= time + 0.25:
		boss.finish_attack()


func _strike(from: float, to: float) -> void:
	for player in boss.get_living_players():
		if player in _hit:
			continue
		var offset := player.global_position - boss.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > data.leaf_reach:
			continue
		var angle := _forward.signed_angle_to(offset.normalized(), Vector3.UP)
		var margin := LEAF_HALF_WIDTH / maxf(distance, 1.0)
		if angle < minf(from, to) - margin or angle > maxf(from, to) + margin:
			continue
		_hit.append(player)
		boss.hit_player(player, data.sweep_damage, HitData.HitStrength.HEAVY, 9.0, boss.global_position)


## Where the leaf is, left of the front being positive.
func _angle(t: float) -> float:
	return _side * deg_to_rad(data.sweep_half_arc_degrees) * (1.0 - 2.0 * t)


func _windup() -> float:
	return phase_value(data.sweep_windup)
