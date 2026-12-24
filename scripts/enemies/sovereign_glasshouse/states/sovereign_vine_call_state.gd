class_name SovereignVineCallState
extends SovereignState
## Drives its roots through the pipes: flytrap tendrils come up through the hatches nearest to the players.


const COOLDOWN := 13.0
const CLIP_STRIKE := 0.75
const CLIP_LENGTH := 1.4

var _called: bool = false


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Vine_Call", COOLDOWN)
	_called = false
	boss.anim_controller.play(&"Vine_Call", 0.1, 1.0, true)


func _tick(_delta: float) -> void:
	if not _called and elapsed >= CLIP_STRIKE:
		_called = true
		boss.vfx.stamp()
		boss.call_tendrils()
	if elapsed >= CLIP_LENGTH:
		boss.finish_attack()
