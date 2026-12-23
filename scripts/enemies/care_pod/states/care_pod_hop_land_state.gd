class_name CarePodHopLandState
extends EnemyState
## 0.25s Landing settle. Immediately transitions into Nova_PlantWindup if cooldown is ready!

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	pod.set_airborne(false)
	pod.movement.halt_immediately()
	pod.anim_controller.play_scaled_to_duration(
		&"Hop_Land",
		pod.nova_attack.hop_land_duration,
		0.04,
		true
	)
	pod.emit_vfx_event(&"hop_land_tap", {})


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed += delta
	if _elapsed >= pod.nova_attack.hop_land_duration:
		if pod.ai.is_out_of_steam():
			state_machine.transition_to(&"Steam_Out")
		elif pod.ai.should_start_nova():
			state_machine.transition_to(&"Nova_PlantWindup")
		else:
			state_machine.transition_to(&"Idle")
