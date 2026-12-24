class_name ScrapMagpieScratchState
extends EnemyState
## On the floor, digging up scrap of its own. Any hit chases it off empty-handed.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_remaining = magpie.magpie_data.scratch_duration
	magpie.movement.stop_horizontal()
	magpie.land()
	magpie.anim_controller.play(&"Scratch", 0.15)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.0:
		return
	var magpie := enemy as ScrapMagpieEnemy
	magpie.take_scrap()
	magpie.emit_vfx_event(&"grabbed", {})
	state_machine.transition_to(&"Carry_Move")
