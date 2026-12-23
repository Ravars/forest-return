class_name ThumperPylonSlamHoistWindupState
extends EnemyState
## The weight ratchets up under a filling disc. Hit hard enough now, it jams.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed = 0.0
	pylon.begin_hoist()
	pylon.ai.note_hoist()
	pylon.movement.halt_immediately()
	pylon.anim_controller.play_scaled_to_duration(&"Slam_HoistWindup", pylon.beat_data.hoist_duration, 0.05, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as ThumperPylonEnemy).beat_data.hoist_duration:
		state_machine.transition_to(&"Slam_ImpactRing")
