class_name HarvesterP1MissileBarrageState
extends HarvesterState
## Homing scrap missiles from the shoulder pod. The Tank's Root-Slam can send them back.

const CLIP_LENGTH := 1.40
const FIRST_SHOT := 0.33
const SHOT_INTERVAL := 0.20
const RECOILS := 4

var _fired: int = 0
var _total: int = 0


func _begin(_context: Dictionary) -> void:
	_fired = 0
	_total = boss.get_missile_count()
	boss.ai.begin_attack(&"P1_MissileBarrage", data.missile_cooldown)
	boss.anim_controller.play(&"P1_MissileBarrage", 0.08, 1.0, true)


func _tick(delta: float) -> void:
	boss.movement.face_direction(aim_direction(), delta, 0.6)
	# Spread over the clip's four recoils; larger salvos leave in pairs.
	while _fired < _total and elapsed >= FIRST_SHOT + SHOT_INTERVAL * float(_fired * RECOILS / maxi(_total, RECOILS)):
		boss.spawn_homing_missile(_fired)
		_fired += 1
	if elapsed >= CLIP_LENGTH:
		boss.finish_attack()
