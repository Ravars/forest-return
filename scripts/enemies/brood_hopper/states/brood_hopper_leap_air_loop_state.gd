class_name BroodHopperLeapAirLoopState
extends EnemyState

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	hopper.set_player_body_passthrough(true)
	var dir := hopper.get_leap_direction()
	hopper.movement.apply_impulse(dir * hopper.spawn_data.leap_horizontal_speed, hopper.spawn_data.leap_vertical_impulse, 4.0)
	hopper.anim_controller.play(&"Leap_AirLoop", 0.05, true)


func exit() -> void:
	(enemy as BroodHopperEnemy).set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed += delta
	if _elapsed >= 0.18 and (hopper.is_on_floor() or _elapsed >= hopper.spawn_data.leap_air_duration):
		state_machine.transition_to(&"Leap_LandAndShake")
