class_name ScrapIsopodSlamWindupState
extends EnemyState
## Shell Slam: curls up on the spot while a danger disc fills, then hops onto it.
## The landing point locks when the disc appears. A heavy hit cracks the shell and cancels the slam.

var _elapsed: float = 0.0
var _airborne: bool = false
var _start: Vector3 = Vector3.ZERO
var _landing: Vector3 = Vector3.ZERO


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	var attack := isopod.roll_attack
	_elapsed = 0.0
	_airborne = false
	isopod.slams_in_a_row += 1
	isopod.set_armored_curl(true)
	isopod.movement.halt_immediately()

	var direction := isopod.sensor.get_direction_to_target()
	if direction.length_squared() < 0.0001:
		direction = isopod.movement.get_forward()
	isopod.movement.face_direction(direction, 1.0, 20.0)
	_start = isopod.global_position
	var leg := ScrapIsopodRoute.trace_leg(isopod, _start, direction)
	var reach := minf(minf(attack.slam_hop_distance, isopod.sensor.get_distance_to_target()), _start.distance_to(leg["to"]))
	_landing = _start + direction * reach

	isopod.anim_controller.play_scaled_to_duration(&"Curl_Enter", attack.slam_curl_duration, 0.05, true)
	isopod.emit_vfx_event(&"slam_telegraph", {
		"position": _landing,
		"duration": attack.slam_curl_duration + attack.slam_air_duration,
	})


func exit() -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.model_root.position.y = 0.0
	isopod.set_ally_passthrough(false)
	isopod.set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	var attack := isopod.roll_attack
	_elapsed += delta
	if _elapsed < attack.slam_curl_duration:
		return
	if not _airborne:
		_airborne = true
		isopod.set_player_body_passthrough(true)
		isopod.set_ally_passthrough(true)
		isopod.anim_controller.play(&"Roll_ChargeWindup", 0.03, 1.4, true)
		isopod.movement.apply_impulse((_landing - _start) / attack.slam_air_duration, 0.0, 0.1)
		isopod.emit_vfx_event(&"slam_takeoff", {})
	var f := clampf((_elapsed - attack.slam_curl_duration) / attack.slam_air_duration, 0.0, 1.0)
	# Hangs at the top, then drops hard.
	isopod.model_root.position.y = attack.slam_hop_height * (1.0 - pow(absf(2.0 * pow(f, 0.75) - 1.0), 2.4))
	if f >= 1.0:
		isopod.movement.halt_immediately()
		state_machine.transition_to(&"Slam_Land")
