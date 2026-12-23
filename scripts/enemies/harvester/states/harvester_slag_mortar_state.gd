class_name HarvesterSlagMortarState
extends HarvesterState
## The chimneys lob molten slag. Each shot marks its landing spot and leaves a burning pool.

const CLIP_LENGTH := 1.50
const FIRST_SHOT := 0.52
const SHOT_INTERVAL := 0.17
const RECOILS := 4

var _spots: PackedVector3Array = PackedVector3Array()
var _fired: int = 0


func _begin(_context: Dictionary) -> void:
	_fired = 0
	_spots = boss.plan_slag_volley()
	boss.ai.begin_attack(&"Slag_Mortar", data.slag_cooldown)
	boss.anim_controller.play(&"Slag_Mortar", 0.08, 1.0, true)


func _tick(_delta: float) -> void:
	while _fired < _spots.size() and elapsed >= FIRST_SHOT + SHOT_INTERVAL * float(_fired * RECOILS / maxi(_spots.size(), RECOILS)):
		boss.launch_slag(_spots[_fired], _fired)
		_fired += 1
	if elapsed >= CLIP_LENGTH:
		boss.finish_attack()
