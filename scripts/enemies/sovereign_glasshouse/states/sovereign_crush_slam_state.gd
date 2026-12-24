class_name SovereignCrushSlamState
extends SovereignState
## Answer to anyone hugging the throne: it rears up and drops. The ring that follows has to be dashed through.


const COOLDOWN := 7.0
const CLIP_STRIKE := 0.90
const CLIP_LENGTH := 1.7
const RING_GAP := 0.5

var _struck: bool = false
var _rings_left: int = 0
var _windup: float = 1.0


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Crush_Slam", COOLDOWN)
	_struck = false
	_windup = phase_value(data.slam_windup)
	_rings_left = phase_value(data.slam_rings)
	boss.anim_controller.play(&"Crush_Slam", 0.1, CLIP_STRIKE / _windup, true)
	boss.vfx.warn_disc(boss.global_position, data.slam_radius, _windup)


func exit() -> void:
	boss.vfx.clear_warning()


func _tick(_delta: float) -> void:
	if not _struck:
		if elapsed < _windup:
			return
		_struck = true
		_rings_left -= 1
		boss.anim_controller.play(&"Crush_Slam", 0.0, 1.0)
		boss.release_slam()
	var since := elapsed - _windup
	if _rings_left > 0 and since >= RING_GAP:
		_rings_left -= 1
		boss.release_shock_ring()
	if since >= CLIP_LENGTH - CLIP_STRIKE:
		boss.finish_attack()
