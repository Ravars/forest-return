class_name CarePodHitReactState
extends EnemyState
## 0.22s Bobblehead Flinch with knockback displacement (Strong form shoves far!).

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	pod.set_danger_ring_visible(false)
	pod.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	var is_heavy: bool = bool(context.get("heavy", false))
	if hit_data != null:
		var scale := pod.stats.heavy_stagger_knockback_scale if is_heavy else pod.stats.light_hit_knockback_scale
		pod.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * scale, 14.0)

	pod.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		pod.stats.hit_react_duration,
		0.03,
		true
	)
	pod.emit_vfx_event(&"care_pod_leaf_flakes", {})


func physics_update(delta: float) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed += delta
	if _elapsed >= pod.stats.hit_react_duration:
		if pod.ai.should_evade_hop():
			state_machine.transition_to(&"Hop_Takeoff")
		else:
			state_machine.transition_to(&"Idle")
