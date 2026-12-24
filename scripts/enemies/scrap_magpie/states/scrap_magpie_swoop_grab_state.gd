class_name ScrapMagpieSwoopGrabState
extends EnemyState
## Dips down and the magnet pulls the heap in. A hit before that leaves the scrap where it is.

## Part of the clip at which the beak touches the floor.
const TOUCH := 0.6

var _elapsed: float = 0.0
var _taken: bool = false
var _pile: CompactorScrapPile = null


func enter(context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed = 0.0
	_taken = false
	_pile = context.get("pile", null)
	if is_instance_valid(_pile):
		_pile.eater = magpie
	magpie.movement.stop_horizontal()
	magpie.land()
	magpie.anim_controller.play_scaled_to_duration(&"Swoop_Grab", magpie.magpie_data.grab_duration, 0.06, true)
	if is_instance_valid(_pile):
		magpie.emit_vfx_event(&"magnet_pull", {"position": _pile.global_position})


func exit() -> void:
	if not _taken and is_instance_valid(_pile) and not _pile.is_queued_for_deletion():
		_pile.eater = null
	_pile = null


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed += delta
	if not _taken:
		if not is_instance_valid(_pile) or _pile.is_queued_for_deletion():
			state_machine.transition_to(&"Fly_Move")
			return
		magpie.movement.face_position(_pile.global_position, delta, 1.5)
		if _elapsed >= magpie.magpie_data.grab_duration * TOUCH:
			_taken = true
			_pile.queue_free()
			magpie.take_scrap()
			magpie.fly()
			magpie.emit_vfx_event(&"grabbed", {})
	if _elapsed >= magpie.magpie_data.grab_duration:
		state_machine.transition_to(&"Carry_Move")
