class_name CarePodHopAirLoopState
extends EnemyState
## Airborne parabolic hop arc passing cleanly over puddles and enemies.

var _elapsed: float = 0.0
var _start_pos: Vector3 = Vector3.ZERO
var _target_pos: Vector3 = Vector3.ZERO


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	_start_pos = context.get("start_pos", pod.global_position)
	_target_pos = context.get("target_pos", pod.ai.pick_hop_target_position())

	pod.set_airborne(true)
	pod.movement.halt_immediately()
	pod.anim_controller.play(&"Hop_AirLoop", 0.04, 1.0, true)


func exit() -> void:
	var pod := enemy as CarePodEnemy
	pod.set_airborne(false)


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	var attack := pod.nova_attack
	_elapsed += delta
	var duration := maxf(attack.hop_air_duration, 0.1)
	var t := clampf(_elapsed / duration, 0.0, 1.0)

	var pos := _start_pos.lerp(_target_pos, t)
	pos.y = _start_pos.y + 4.0 * attack.hop_arc_height * t * (1.0 - t)
	pod.global_position = pos

	if pod.sensor.has_valid_target():
		pod.movement.face_direction(pod.sensor.get_direction_to_target(), delta, 0.8)

	if t >= 1.0:
		pod.global_position = pod.snap_to_floor(_target_pos)
		state_machine.transition_to(&"Hop_Land")
