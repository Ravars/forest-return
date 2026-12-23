class_name CarePodNovaPlantWindupState
extends EnemyState
## 0.80s Planted Telegraph.
## Immobile, with the six seed lines drawn on the floor. A heavy hit (or a few light ones) kicks it: see CarePodEnemy._kick.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	pod.movement.halt_immediately()
	pod.begin_hiss()
	pod.set_danger_ring_visible(true)
	pod.anim_controller.play_scaled_to_duration(
		&"Nova_PlantWindup",
		pod.nova_attack.telegraph_duration,
		0.05,
		true
	)
	pod.emit_vfx_event(&"nova_lines", {
		"directions": pod.get_nova_directions(),
		"duration": pod.nova_attack.telegraph_duration + pod.nova_attack.nova_release_time,
		"second": false,
		"root_spots": pod.get_root_spots(),
	})


func exit() -> void:
	var pod := enemy as CarePodEnemy
	pod.set_danger_ring_visible(false)


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	var duration := maxf(pod.nova_attack.telegraph_duration, 0.1)
	_elapsed += delta
	pod.set_danger_ring_progress(_elapsed / duration)

	if _elapsed >= duration:
		state_machine.transition_to(&"Nova_Burst")
