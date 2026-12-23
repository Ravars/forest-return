class_name CarePodHopTakeoffState
extends EnemyState
## 0.25s Tripod crouch -> launch. Heavy/Death interruptible.

var _elapsed: float = 0.0
var _target_pos: Vector3 = Vector3.ZERO


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	pod.ai.note_hop()
	pod.ai.queued_evade_hop = false
	pod.ai.reset_reposition_timer()
	pod.movement.halt_immediately()

	_target_pos = pod.ai.pick_hop_target_position()
	pod.anim_controller.play_scaled_to_duration(
		&"Hop_Takeoff",
		pod.nova_attack.hop_takeoff_duration,
		0.04,
		true
	)
	pod.emit_vfx_event(&"hop_takeoff_dust", {})


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed += delta
	if _elapsed >= pod.nova_attack.hop_takeoff_duration:
		state_machine.transition_to(&"Hop_AirLoop", {
			"start_pos": pod.global_position,
			"target_pos": _target_pos,
		})
