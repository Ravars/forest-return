class_name LotusTenderPollenSwipeState
extends EnemyState
## Sweeps the ground before it with burning pollen, then goes back to its ring if one was open.

const RECOVERY := 0.3
## Where the arm passes the front in the clip, as a part of its length.
const CONTACT := 0.69

var _elapsed: float = 0.0
var _struck: bool = false
var _channel_left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var tender := enemy as LotusTenderEnemy
	_elapsed = 0.0
	_struck = false
	_channel_left = context.get("left", 0.0)
	tender.note_swipe()
	tender.movement.halt_immediately()
	tender.face_target()
	tender.vfx.open_ring(_channel_left > 0.0)
	tender.anim_controller.play_scaled_to_duration(&"SolarPollen_Swipe", tender.tender_data.swipe_windup / CONTACT, 0.06, true)


func exit() -> void:
	(enemy as LotusTenderEnemy).vfx.fan.clear()
	(enemy as LotusTenderEnemy).vfx.open_ring(false)


func physics_update(delta: float) -> void:
	var tender := enemy as LotusTenderEnemy
	var windup := tender.tender_data.swipe_windup
	_elapsed += delta
	tender.movement.stop_horizontal()
	if not _struck:
		tender.vfx.show_swipe(clampf(_elapsed / windup, 0.0, 1.0))
		if _elapsed >= windup:
			_struck = true
			tender.vfx.fan.clear()
			tender.emit_vfx_event(&"swipe")
			tender.swipe()
	elif _elapsed >= windup + RECOVERY:
		if _channel_left > 0.4:
			state_machine.transition_to(&"Sanctuary_Channel", {"left": _channel_left})
		else:
			state_machine.transition_to(&"Move_Follow")
