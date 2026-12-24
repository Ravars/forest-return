class_name LotusTenderSanctuaryChannelState
extends EnemyState
## Stands still and pulses. Whoever holds the ring is mended.

var _left: float = 0.0
var _to_pulse: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var tender := enemy as LotusTenderEnemy
	_left = context.get("left", tender.tender_data.channel_duration)
	_to_pulse = tender.tender_data.pulse_interval
	tender.movement.halt_immediately()
	tender.vfx.open_ring(true)
	tender.anim_controller.play(&"Sanctuary_ChannelLoop", 0.12)


func exit() -> void:
	(enemy as LotusTenderEnemy).vfx.open_ring(false)


func physics_update(delta: float) -> void:
	var tender := enemy as LotusTenderEnemy
	_left -= delta
	_to_pulse -= delta
	tender.movement.stop_horizontal()
	if _to_pulse <= 0.0:
		_to_pulse += tender.tender_data.pulse_interval
		tender.pulse()
	if _left <= 0.0:
		state_machine.transition_to(&"Sanctuary_Close")
	elif tender.wants_swipe():
		state_machine.transition_to(&"Pollen_Swipe", {"left": _left})
