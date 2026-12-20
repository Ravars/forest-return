class_name BroodHopperLeapCrouchWindupState
extends EnemyState

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	hopper.movement.halt_immediately()
	if hopper.sensor.has_valid_target():
		var dir := hopper.sensor.get_direction_to_target()
		hopper.set_leap_direction(dir)
		hopper.movement.face_direction(dir, 1.0, 100.0)
	hopper.anim_controller.play_scaled_to_duration(&"Leap_CrouchWindup", hopper.spawn_data.leap_windup_duration, 0.05, true)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed += delta
	if _elapsed >= hopper.spawn_data.leap_windup_duration:
		state_machine.transition_to(&"Leap_AirLoop")
