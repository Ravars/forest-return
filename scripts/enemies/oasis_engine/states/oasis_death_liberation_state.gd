class_name OasisDeathLiberationState
extends OasisState
## The pump stops. The plant takes its water back, and the desert blooms.

const CLIP_COLLAPSE := 1.5

var _collapsed: bool = false
var _liberated: bool = false
var _duration: float = 0.0


func _begin(_context: Dictionary) -> void:
	_collapsed = false
	_liberated = false
	boss.vfx.clear_all()
	boss.frees_plant = BossShutdown.is_first_victory(boss)
	_duration = data.death_liberation_duration if boss.frees_plant else BossShutdown.DURATION
	if not boss.frees_plant:
		BossShutdown.play(boss, &"Stagger_Fall", 0.95, 4.5)
		return
	boss.anim_controller.play_scaled_to_duration(&"Death_Liberation", data.death_liberation_duration, 0.08, true)


func _tick(_delta: float) -> void:
	if boss.frees_plant and not _collapsed and elapsed >= CLIP_COLLAPSE:
		_collapsed = true
		boss.vfx.bloom()
	if not _liberated and elapsed >= _duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
