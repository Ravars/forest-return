class_name ThumperPylonSlamImpactRingState
extends EnemyState
## The weight hits the floor. A heavy hit still jams it here and takes the rings back.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed = 0.0
	pylon.anim_controller.play_scaled_to_duration(&"Slam_ImpactRing", pylon.beat_data.impact_duration, 0.02, true)
	pylon.slam()


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as ThumperPylonEnemy).beat_data.impact_duration:
		state_machine.transition_to(&"Slam_Retract")
