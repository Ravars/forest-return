class_name CollectorComboState
extends CollectorState
## Slash, slash back, and the saw comes down. It steps in with each, and aims again in between; the last one leaves it
## bent over for a moment. Raging, the last blow also sends a crack along the floor.

const CLIPS: Array[StringName] = [&"Combo_1", &"Combo_2", &"Combo_3"]
const HIT: Array[float] = [0.52, 0.38, 0.58]
const END: Array[float] = [0.72, 0.56, 1.30]
const STEP: Array[float] = [1.3, 1.5, 1.0]
const STEP_TIME := 0.2
const REACH := 1.5
const RADIUS := 2.0
const DAMAGE := 11.0
const SLAM_DAMAGE := 20.0
const SLAM_LENGTH := 4.2
const CRACK_LENGTH := 10.0
const SLAM_WIDTH := 1.9
## Farther than this after a slash, it lets the player go.
const GIVE_UP := 6.0

var _step: int = 0
var _has_hit: bool = false
var _way: Vector3 = Vector3.FORWARD
var _mark: Vector3 = Vector3.ZERO


func _begin(_context: Dictionary) -> void:
	collector.begin_attack(name)
	_start(0)


func exit() -> void:
	collector.set_player_body_passthrough(false)


func _start(step: int) -> void:
	_step = step
	elapsed = 0.0
	_has_hit = false
	_way = collector.aim()
	collector.movement.face_direction(_way, 1.0, 100.0)
	var haste := collector.haste()
	play(CLIPS[step], 0.08, haste)
	_mark = collector.global_position + _way * (STEP[step] + REACH)
	if step < 2:
		warn_circle(_mark + Vector3.UP * 0.07, RADIUS, HIT[step] / haste)
	else:
		warn_lane(ground(), _way, _slam_length(), SLAM_WIDTH, HIT[step] / haste)


func _slam_length() -> float:
	return CRACK_LENGTH if collector.enraged else SLAM_LENGTH


func _tick(_delta: float) -> void:
	var haste := collector.haste()
	var until := HIT[_step] / haste - elapsed
	if until > 0.0 and until <= STEP_TIME:
		collector.movement.apply_impulse(_way * STEP[_step] / STEP_TIME, 0.0, 0.1)
	if until <= 0.0 and not _has_hit:
		_has_hit = true
		collector.movement.halt_immediately()
		_hit()
	if elapsed < END[_step] / haste:
		return
	if _step == 2 or not collector.sensor.has_valid_target() or collector.sensor.get_distance_to_target() > GIVE_UP:
		collector.end_attack()
	else:
		_start(_step + 1)


func _hit() -> void:
	if _step < 2:
		var turn := -1.0 if _step == 0 else 1.0
		var at := collector.global_transform
		at.origin += Vector3.UP * 1.15
		SharedFx.slash(host(), at, 1.2, 3.4, -95.0 * turn, 190.0 * turn, CollectorEnemy.COLOR_SPARK, 0.2)
		collector.strike_circle(_mark, RADIUS, DAMAGE, HitData.HitStrength.MID, 4.0)
		collector.cue(CollectorEnemy.SAW_SWING)
		return
	collector.strike_lane(collector.global_position, _way, _slam_length(), SLAM_WIDTH, SLAM_DAMAGE, 8.0)
	collector.cue(CollectorEnemy.SLAM)
	collector.shake(0.35)
	SharedFx.shockwave(host(), ground(_way * 1.6), 2.6, CollectorEnemy.COLOR_SPARK, 0.3)
	for i in int(_slam_length() / 1.5):
		SharedFx.burst(host(), ground(_way * (1.5 + 1.5 * i)), SharedFx.SHARD, Color("#8B8174"), 6, 6.0, 0.45, 0.3, 14.0)
