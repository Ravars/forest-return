class_name OasisDeathLiberationState
extends OasisState
## The pump stops. The plant takes its water back, and the desert blooms.

const CLIP_COLLAPSE := 1.5

var _collapsed: bool = false
var _liberated: bool = false


func _begin(_context: Dictionary) -> void:
	_collapsed = false
	_liberated = false
	boss.vfx.clear_all()
	boss.anim_controller.play_scaled_to_duration(&"Death_Liberation", data.death_liberation_duration, 0.08, true)


func _tick(_delta: float) -> void:
	if not _collapsed and elapsed >= CLIP_COLLAPSE:
		_collapsed = true
		boss.vfx.bloom()
	if not _liberated and elapsed >= data.death_liberation_duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
