class_name ScrapMagpieBeakStuckState
extends EnemyState
## The magnet has caught on metal: flaps, tugs and takes bonus damage until it comes free.

const FREE_TIME := 0.45
const COVER_HEIGHT := 0.3

var _elapsed: float = 0.0
var _pulling_free: bool = false


func enter(context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed = 0.0
	_pulling_free = false
	magpie.movement.halt_immediately()
	magpie.land(COVER_HEIGHT if context.get("on_cover", false) else 0.0)
	magpie.health.damage_multiplier = magpie.magpie_data.stuck_damage_multiplier
	magpie.anim_controller.play(&"Beak_Stuck", 0.06)
	magpie.emit_vfx_event(&"beak_caught", {})


func exit() -> void:
	var magpie := enemy as ScrapMagpieEnemy
	magpie.health.damage_multiplier = 1.0
	magpie.ai.be_careful()
	if not magpie.health.is_dead:
		magpie.fly()


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed += delta
	if not _pulling_free:
		if _elapsed >= magpie.magpie_data.stuck_duration:
			_pulling_free = true
			magpie.health.damage_multiplier = 1.0
			magpie.fly()
			magpie.anim_controller.play_scaled_to_duration(&"Beak_Free", FREE_TIME, 0.04, true)
			magpie.emit_vfx_event(&"beak_free", {})
	elif _elapsed >= magpie.magpie_data.stuck_duration + FREE_TIME:
		state_machine.transition_to(&"Fly_Move")
