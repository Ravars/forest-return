class_name SovereignDeathLiberationState
extends SovereignState
## The machine sinks into moss and lotuses, and the Heart-Tree Seed floats free.


const CLIP_COLLAPSE := 1.5

var _collapsed: bool = false
var _liberated: bool = false


func _begin(_context: Dictionary) -> void:
	_collapsed = false
	_liberated = false
	boss.shields_raised = false
	boss.vfx.clear_all()
	boss.anim_controller.play_scaled_to_duration(&"Death_Liberation", data.death_liberation_duration, 0.06, true)


func _tick(_delta: float) -> void:
	if not _collapsed and elapsed >= CLIP_COLLAPSE:
		_collapsed = true
		boss.vfx.bloom()
	if not _liberated and elapsed >= data.death_liberation_duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
