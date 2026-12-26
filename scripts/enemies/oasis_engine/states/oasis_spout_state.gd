class_name OasisSpoutState
extends OasisState
## Phase 3: pumps the last of its water into the air; it comes down in heavy drops on and around the players.

const COOLDOWN := 10.0
const FIRST := 0.25
const BETWEEN := 0.5
const CLIP_LENGTH := 1.2

var _done: int = 0


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Spout", COOLDOWN)
	_done = 0
	boss.anim_controller.play(&"Spout", 0.12, 1.0, true)


func _tick(delta: float) -> void:
	boss.turn_towards(aim_direction(), delta, 1.5)
	if _done < data.spout_volleys and elapsed >= FIRST + BETWEEN * _done:
		_volley()
		_done += 1
	if elapsed >= maxf(CLIP_LENGTH, FIRST + BETWEEN * data.spout_volleys) + 0.4:
		boss.finish_attack()


func _volley() -> void:
	boss.vfx.splash(1.0)
	var target := boss.predict_player_position(_done, 0.3)
	var spin := randf() * TAU
	OasisWaterDrop.throw_at(boss, target)
	for i in data.spout_drops - 1:
		var out := Vector3(3.8, 0.0, 0.0).rotated(Vector3.UP, spin + TAU * float(i) / float(data.spout_drops - 1))
		OasisWaterDrop.throw_at(boss, target + out)
