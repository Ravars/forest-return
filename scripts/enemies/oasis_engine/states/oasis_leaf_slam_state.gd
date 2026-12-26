class_name OasisLeafSlamState
extends OasisState
## Raises a leaf high and slaps it down along a straight lane.

const COOLDOWN := 5.0
## The leaf touches the ground this far into the clip.
const CLIP_IMPACT := 0.10
const RECOVERY := 0.5

var _side: float = 1.0
var _left: int = 1
var _falling: bool = false
var _struck: bool = false
var _start: float = 0.0
var _forward: Vector3 = Vector3.FORWARD


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Leaf_Slam", COOLDOWN)
	_side = 1.0 if randf() < 0.5 else -1.0
	_left = phase_value(data.slams)
	_raise()


func exit() -> void:
	boss.vfx.clear_warnings()


func _raise() -> void:
	_start = elapsed
	_falling = false
	_struck = false
	_forward = aim_direction()
	boss.anim_controller.play_scaled_to_duration(side_clip("Slam_Windup", _side), _windup(), 0.15, true)
	boss.vfx.warn_lane(_forward, data.leaf_reach, data.slam_half_width * 2.0, _windup() + CLIP_IMPACT)
	boss.play_sound("leaf_windup", 0.0)


func _tick(delta: float) -> void:
	var since := elapsed - _start
	boss.turn_towards(_forward, delta, 9.0)
	if since < _windup():
		return
	if not _falling:
		_falling = true
		boss.anim_controller.play(side_clip("Slam", _side), 0.03, 1.0, true)
	if not _struck:
		if since < _windup() + CLIP_IMPACT:
			return
		_struck = true
		_slap()
	if since < _windup() + CLIP_IMPACT + RECOVERY:
		return
	_left -= 1
	if _left > 0:
		_side = -_side
		_raise()
	else:
		boss.finish_attack()


func _slap() -> void:
	boss.vfx.clear_warnings()
	boss.vfx.slap(_forward, data.leaf_reach)
	boss.play_sound("leaf_slam")
	for player in boss.get_living_players():
		var offset := player.global_position - boss.global_position
		offset.y = 0.0
		var along := offset.dot(_forward)
		if along < 0.0 or along > data.leaf_reach + 0.3 or absf(offset.cross(_forward).y) > data.slam_half_width + 0.2:
			continue
		# Pushed off to the side of the leaf, not along it.
		var beside := boss.global_position + _forward * along
		boss.hit_player(player, data.slam_damage, HitData.HitStrength.HEAVY, 8.0, beside)


func _windup() -> float:
	return phase_value(data.slam_windup)
