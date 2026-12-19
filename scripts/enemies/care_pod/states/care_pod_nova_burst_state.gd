class_name CarePodNovaBurstState
extends EnemyState
## 0.35s Active 6-Seed Radial Nova. Death-only interruptible.

var _elapsed: float = 0.0
var _fired: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	_fired = false
	pod.movement.halt_immediately()
	pod.anim_controller.play_scaled_to_duration(
		&"Nova_Burst",
		pod.nova_attack.active_duration,
		0.03,
		true
	)


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	var attack := pod.nova_attack
	_elapsed += delta

	if not _fired and _elapsed >= attack.nova_release_time:
		_fired = true
		pod.spawn_thorn_seed_nova()
		pod.emit_vfx_event(&"nova_burst_flash", {
			"primary_color": Color.html("#FF4522"),
			"accent_color": Color.html("#689938"),
		})

	if _elapsed >= attack.active_duration:
		state_machine.transition_to(&"Nova_Recovery")
