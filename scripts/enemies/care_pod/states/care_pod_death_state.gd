class_name CarePodDeathState
extends EnemyState
## 0.70s Botanical Seed-Pod Liberation Death (terminal state).

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	_finished = false

	pod.set_airborne(false)
	pod.set_danger_ring_visible(false)
	pod.disable_combat_collisions()
	pod.movement.halt_immediately()

	pod.anim_controller.play_scaled_to_duration(
		&"Death",
		pod.stats.death_duration,
		0.05,
		true
	)
	pod.emit_vfx_event(&"seed_pod_liberation_death", {
		"leaf_color": Color.html("#689938"),
		"is_botanical_hybrid": true,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var pod := enemy as CarePodEnemy
	_elapsed += delta
	if _elapsed >= pod.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if pod.free_on_death:
			pod.queue_free()
