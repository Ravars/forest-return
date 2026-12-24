class_name SovereignSapRainState
extends SovereignState
## Squeezes the cracked dome three times; every squeeze throws sap at the players and around them.


const COOLDOWN := 9.0
const SQUEEZES: Array[float] = [0.52, 0.82, 1.12]
const CLIP_LENGTH := 1.6

var _done: int = 0


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Sap_Rain", COOLDOWN)
	_done = 0
	boss.anim_controller.play(&"Sap_Rain", 0.1, 1.0, true)


func _tick(delta: float) -> void:
	boss.turn_towards(aim_direction(), delta, 1.5)
	if _done < SQUEEZES.size() and elapsed >= SQUEEZES[_done]:
		_squeeze()
		_done += 1
	if elapsed >= CLIP_LENGTH + 0.5:
		boss.finish_attack()


func _squeeze() -> void:
	boss.vfx.squirt()
	var target := boss.predict_player_position(_done, 0.35)
	var spin := randf() * TAU
	var count: int = phase_value(data.sap_globs_per_squeeze)
	for i in count:
		var at := target
		if i > 0:
			at += Vector3(3.4, 0.0, 0.0).rotated(Vector3.UP, spin + TAU * float(i) / float(count - 1))
		SapDrop.throw_at(boss, at, i == 0)
