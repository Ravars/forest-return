class_name BroodHopperLeapLandAndShakeState
extends EnemyState

var _elapsed: float = 0.0
var _spawned: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	_spawned = false
	hopper.movement.halt_immediately()
	hopper.start_attack_cooldown(hopper.spawn_data.cooldown)
	hopper.anim_controller.play_scaled_to_duration(&"Leap_LandAndShake", hopper.spawn_data.leap_land_shake_duration, 0.04, true)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed += delta
	if not _spawned and _elapsed >= 0.18:
		_spawned = true
		hopper.spawn_tadpole_wave()
	if _elapsed >= hopper.spawn_data.leap_land_shake_duration:
		hopper.start_state_delay()
		state_machine.transition_to(&"Move_SmallHop")
