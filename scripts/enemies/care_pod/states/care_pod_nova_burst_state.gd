class_name CarePodNovaBurstState
extends EnemyState
## 0.35s 6-Seed Radial Nova. Below half health a second one follows, turned to cover the first one's gaps.
## Death-only interruptible.

var _elapsed: float = 0.0
var _novas_fired: int = 0
var _nova_count: int = 1


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	_novas_fired = 0
	_nova_count = 2 if pod.wants_second_nova() else 1
	pod.movement.halt_immediately()
	_play_burst(pod)


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	var attack := pod.nova_attack
	_elapsed += delta

	if _novas_fired < _nova_count and _elapsed >= attack.nova_release_time + attack.second_nova_delay * _novas_fired:
		pod.spawn_thorn_seed_nova(attack.second_nova_turn_degrees * _novas_fired)
		pod.emit_vfx_event(&"nova_burst_flash", {})
		_novas_fired += 1
		if _novas_fired == 2:
			_play_burst(pod)
		elif _nova_count == 2:
			pod.emit_vfx_event(&"nova_lines", {
				"directions": pod.get_nova_directions(attack.second_nova_turn_degrees),
				"duration": attack.second_nova_delay,
				"second": true,
			})

	if _elapsed >= attack.active_duration + attack.second_nova_delay * (_nova_count - 1):
		state_machine.transition_to(&"Nova_Recovery")


func _play_burst(pod: CarePodEnemy) -> void:
	pod.anim_controller.play_scaled_to_duration(&"Nova_Burst", pod.nova_attack.active_duration, 0.03, true)
