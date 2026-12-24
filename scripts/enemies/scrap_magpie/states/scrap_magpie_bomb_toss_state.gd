class_name ScrapMagpieBombTossState
extends EnemyState
## Throws. After a miss the bare magnet drags it to the floor.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed = 0.0
	magpie.movement.stop_horizontal()
	magpie.anim_controller.play_scaled_to_duration(&"Bomb_Toss", 0.4, 0.03, true)
	magpie.toss_bomb(context.get("landing", magpie.global_position))


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed += delta
	# One frame more than the flight, so the outcome is known.
	if _elapsed < magpie.magpie_data.bomb_flight + 0.05:
		return
	state_machine.transition_to(&"Fly_Move" if magpie.last_bomb_hit else &"Beak_Stuck")
