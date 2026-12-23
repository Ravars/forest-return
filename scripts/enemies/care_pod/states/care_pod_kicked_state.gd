class_name CarePodKickedState
extends EnemyState
## The player hit the hissing pod hard enough to send it flying. Its nova goes off where it comes
## down, or against the first wall or enemy it meets, and hurts enemies only.

var _elapsed: float = 0.0
var _duration: float = 0.5
var _start: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _kicker: Node = null


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	var attack := pod.nova_attack
	_elapsed = 0.0
	_kicker = context.get("kicker", null)
	_direction = context.get("direction", -pod.movement.get_forward())
	_start = pod.global_position
	var distance := pod.trace_clear_distance(_direction, attack.kick_distance, 0.5)
	_target = _start + _direction * distance
	_duration = maxf(attack.kick_air_duration * distance / attack.kick_distance, 0.12)
	pod.set_airborne(true)
	pod.movement.halt_immediately()
	pod.hurtbox.invulnerable = true
	pod.is_out_of_control = true
	pod.start_attack_cooldown(attack.cooldown)
	pod.anim_controller.play(&"Hop_AirLoop", 0.03, 1.6, true)
	pod.emit_vfx_event(&"pod_kicked", {"target": _target, "duration": _duration, "direction": _direction})


func exit() -> void:
	var pod := enemy as CarePodEnemy
	pod.set_airborne(false)
	pod.is_out_of_control = false
	pod.model_root.rotation.x = 0.0
	if not pod.health.is_dead:
		pod.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed += delta
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var at := _start.lerp(_target, t)
	at.y = _start.y + 4.0 * pod.nova_attack.kick_arc_height * t * (1.0 - t)
	pod.global_position = at
	pod.model_root.rotation.x = -TAU * t
	var bumped := _elapsed > 0.05 and not pod.find_allies_within(pod.nova_attack.kick_contact_radius, _direction).is_empty()
	if t < 1.0 and not bumped:
		return
	pod.global_position = pod.snap_to_floor(Vector3(at.x, _start.y, at.z))
	pod.pop_kicked_nova(_kicker)
	state_machine.transition_to(&"Steam_Out")
	pod.settle_kick_damage(_kicker)
