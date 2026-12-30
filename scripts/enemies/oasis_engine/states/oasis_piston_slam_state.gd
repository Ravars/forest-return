class_name OasisPistonSlamState
extends OasisState
## The whole pump drives itself into the ground. Everyone close is thrown back, and rings run out across the
## sand, one for each stroke. Also its answer to anyone who will not leave after a stagger.

const COOLDOWN := 8.0
const CLIP_IMPACT := 0.10
const RECOVERY := 0.6

var _strokes: int = 0
var _side: float = 1.0
var _next: float = 0.0


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Piston_Slam", COOLDOWN)
	_strokes = 0
	_side = 1.0 if randf() < 0.5 else -1.0
	var windup := get_windup()
	_next = windup
	boss.anim_controller.play_scaled_to_duration(side_clip("Slam_Windup", _side), windup - CLIP_IMPACT, 0.12, true)
	boss.vfx.warn_disc(boss.global_position, data.piston_radius, windup)
	boss.play_sound("leaf_windup", 0.0)


func exit() -> void:
	boss.vfx.clear_warnings()


func get_windup() -> float:
	return phase_value(data.piston_windup)


func _tick(_delta: float) -> void:
	var strokes: int = phase_value(data.piston_strokes)
	if _strokes < strokes and elapsed >= _next:
		_stroke(_strokes == 0)
		_strokes += 1
		_next += data.piston_gap
	if _strokes >= strokes and elapsed >= _next - data.piston_gap + RECOVERY:
		boss.finish_attack()


func _stroke(first: bool) -> void:
	boss.anim_controller.play(side_clip("Slam", _side), 0.03, 1.0, true)
	_side = -_side
	boss.vfx.pound(data.piston_radius if first else 2.0)
	boss.play_sound("leaf_slam")
	if first:
		boss.vfx.clear_warnings()
		boss.hit_disc(boss.global_position, data.piston_radius, data.piston_damage, HitData.HitStrength.HEAVY, 12.0)
	ShockRingHazard.spawn_at(boss.get_parent(), boss.global_position, data.ring_damage, boss)
