class_name ScrapMagpieHitReactState
extends EnemyState
## Tumbles. Longer, and down to the floor, when the load has just burst in its face.

var _remaining: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	var jolted: bool = context.get("jolted", false)
	_remaining = magpie.stats.stagger_duration if jolted else magpie.stats.hit_react_duration
	magpie.movement.stop_horizontal()
	if jolted:
		magpie.land(0.15)
	magpie.anim_controller.play_scaled_to_duration(&"Hit_React", _remaining, 0.03, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Fly_Move")
